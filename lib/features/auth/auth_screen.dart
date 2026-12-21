import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/i18n/app_locale.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/cloud_service.dart';
import '../../shared/language_selector.dart';
import '../../shared/password_strength.dart';
import '../../state/auth_controller.dart';

enum AuthMode { login, signup, recover }

/// Login, sign-up and password-reset entry screen. Mirrors the original
/// `login.html`, `signup.html` and `recover.html` flows in one adaptive page.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  AuthMode _mode = AuthMode.login;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late bool _keep;
  bool _obscure = true;
  bool _busy = false;
  String? _message;
  bool _messageOk = false;

  @override
  void initState() {
    super.initState();
    _keep = ref.read(cloudServiceProvider).keepSignedIn;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _setMode(AuthMode mode) {
    setState(() {
      _mode = mode;
      _message = null;
      _obscure = true;
    });
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _messageOk = false;
    });
  }

  void _ok(String message) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _messageOk = true;
    });
  }

  static bool _emailOk(String value) =>
      RegExp(r'^\S+@\S+\.\S+$').hasMatch(value.trim());

  String? _validate(Strings strings) {
    if (_mode == AuthMode.signup && _name.text.trim().isEmpty) {
      return strings.t('Enter your name.');
    }
    if (!_emailOk(_email.text)) {
      return strings.t('Enter a valid email address.');
    }
    if (_mode != AuthMode.recover) {
      if (_password.text.length < 6) {
        return strings.t('Password needs at least 6 characters.');
      }
      if (_mode == AuthMode.signup && _password.text != _confirm.text) {
        return strings.t('Passwords do not match.');
      }
    }
    return null;
  }

  Future<void> _submit() async {
    final strings = ref.read(stringsProvider);
    final invalid = _validate(strings);
    if (invalid != null) {
      _fail(invalid);
      return;
    }
    setState(() => _busy = true);
    try {
      final controller = ref.read(authControllerProvider.notifier);
      if (_mode == AuthMode.login) {
        final error = await controller.signIn(
          email: _email.text,
          password: _password.text,
          keep: _keep,
        );
        if (error != null) {
          _fail(strings.t(error));
          return;
        }
      } else if (_mode == AuthMode.signup) {
        final outcome = await controller.signUp(
          name: _name.text,
          email: _email.text,
          password: _password.text,
        );
        if (outcome == SignUpOutcome.confirmEmail) {
          _ok(
            strings.t(
              'Account created. Check your email to confirm it, then log in.',
            ),
          );
        }
      } else {
        await controller.sendReset(_email.text);
        _ok(
          strings.t(
            'If this email has an account, a reset link has been sent. Open it on this phone.',
          ),
        );
      }
    } on AuthFailure catch (e) {
      _fail(strings.t(e.message));
    } catch (_) {
      _fail(strings.t('Something went wrong. Try again.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final title = switch (_mode) {
      AuthMode.login => strings.t('Welcome back'),
      AuthMode.signup => strings.t('Create your account'),
      AuthMode.recover => strings.t('Reset your password'),
    };
    final subtitle = switch (_mode) {
      AuthMode.login => strings.t('Log in to open your salary calendar.'),
      AuthMode.signup => strings.t(
        'Your salary data is saved to your account, so it is safe if you change phones.',
      ),
      AuthMode.recover => strings.t(
        'Enter the email you signed up with. We will send a reset link.',
      ),
    };
    final actionLabel = switch (_mode) {
      AuthMode.login => strings.t('Log in'),
      AuthMode.signup => strings.t('Sign up'),
      AuthMode.recover => strings.t('Send reset link'),
    };

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.72),
              scheme.surface,
              scheme.secondaryContainer.withValues(alpha: 0.45),
            ],
            stops: const [0.0, 0.48, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -30,
              child: _GlowBlob(
                size: 240,
                color: scheme.primary.withValues(alpha: 0.16),
              ),
            ),
            Positioned(
              top: 140,
              left: -50,
              child: _GlowBlob(
                size: 160,
                color: scheme.secondary.withValues(alpha: 0.10),
              ),
            ),
            Positioned(
              bottom: -60,
              left: -20,
              child: _GlowBlob(
                size: 200,
                color: scheme.tertiary.withValues(alpha: 0.12),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 860;
                        final form = _AuthCard(
                          title: title,
                          subtitle: subtitle,
                          actionLabel: actionLabel,
                          mode: _mode,
                          busy: _busy,
                          message: _message,
                          messageOk: _messageOk,
                          obscure: _obscure,
                          keep: _keep,
                          name: _name,
                          email: _email,
                          password: _password,
                          confirm: _confirm,
                          strings: strings,
                          onSubmit: _submit,
                          onModeChanged: _setMode,
                          onToggleObscure: () =>
                              setState(() => _obscure = !_obscure),
                          onKeepChanged: (value) =>
                              setState(() => _keep = value ?? false),
                        );

                        if (!wide) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _BrandHeader(compact: true, strings: strings),
                              const SizedBox(height: 20),
                              form,
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 28),
                                child: _BrandHeader(
                                  compact: false,
                                  strings: strings,
                                ),
                              ),
                            ),
                            Expanded(child: form),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.compact, required this.strings});

  final bool compact;
  final Strings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final icon = Container(
      width: compact ? 64 : 84,
      height: compact ? 64 : 84,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 20 : 26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.tertiary],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Icon(
        Icons.account_balance_wallet_rounded,
        color: scheme.onPrimary,
        size: compact ? 30 : 40,
      ),
    );

    final title = Text(
      strings.t('Salary'),
      style: (compact
              ? theme.textTheme.headlineMedium
              : theme.textTheme.displaySmall)
          ?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: scheme.onSurface,
      ),
    );

    final tagline = Text(
      strings.t('Log in to open your salary calendar.'),
      style: theme.textTheme.bodyLarge?.copyWith(
        color: scheme.onSurfaceVariant,
        height: 1.5,
      ),
    );

    if (compact) {
      return Column(
        children: [
          icon,
          const SizedBox(height: 16),
          title,
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              tagline.data ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(height: 28),
        title,
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: tagline,
        ),
        const SizedBox(height: 28),
        _FeatureLine(
          icon: Icons.cloud_done_outlined,
          text: strings.t(
            'Your salary data is saved to your account, so it is safe if you change phones.',
          ),
        ),
        const SizedBox(height: 12),
        _FeatureLine(
          icon: Icons.lock_outline_rounded,
          text: strings.t(
            'Your data is saved on this device and synced with your account when you are signed in.',
          ),
        ),
        const SizedBox(height: 12),
        _FeatureLine(
          icon: Icons.phone_android_rounded,
          text: strings.t('Keep me signed in on this phone'),
        ),
      ],
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          child: Icon(icon, size: 18, color: scheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.mode,
    required this.busy,
    required this.message,
    required this.messageOk,
    required this.obscure,
    required this.keep,
    required this.name,
    required this.email,
    required this.password,
    required this.confirm,
    required this.strings,
    required this.onSubmit,
    required this.onModeChanged,
    required this.onToggleObscure,
    required this.onKeepChanged,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final AuthMode mode;
  final bool busy;
  final String? message;
  final bool messageOk;
  final bool obscure;
  final bool keep;
  final TextEditingController name;
  final TextEditingController email;
  final TextEditingController password;
  final TextEditingController confirm;
  final Strings strings;
  final VoidCallback onSubmit;
  final ValueChanged<AuthMode> onModeChanged;
  final VoidCallback onToggleObscure;
  final ValueChanged<bool?> onKeepChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isSignup = mode == AuthMode.signup;
    final isRecover = mode == AuthMode.recover;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.08),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AutofillGroup(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (isRecover)
                        IconButton.filledTonal(
                          onPressed: () => onModeChanged(AuthMode.login),
                          tooltip: strings.t('Back to log in'),
                          icon: const Icon(Icons.arrow_back_rounded),
                        )
                      else
                        Expanded(
                          child: _ModeSwitch(
                            mode: mode,
                            strings: strings,
                            onChanged: onModeChanged,
                          ),
                        ),
                      const SizedBox(width: 10),
                      const LanguageSelector(compact: true),
                    ],
                  ),
                  if (isRecover) const SizedBox(height: 18),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: Column(
                      key: ValueKey(mode),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isSignup) ...[
                    TextField(
                      controller: name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: InputDecoration(
                        labelText: strings.t('Name'),
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction:
                        isRecover ? TextInputAction.done : TextInputAction.next,
                    onSubmitted: isRecover ? (_) => onSubmit() : null,
                    decoration: InputDecoration(
                      labelText: strings.t('Email address'),
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
                    ),
                  ),
                  if (!isRecover) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: password,
                      obscureText: obscure,
                      autofillHints: isSignup
                          ? const [AutofillHints.newPassword]
                          : const [AutofillHints.password],
                      textInputAction: isSignup
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: isSignup ? null : (_) => onSubmit(),
                      decoration: InputDecoration(
                        labelText: strings.t('Password'),
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: strings.t(obscure ? 'Show' : 'Hide'),
                          icon: Icon(
                            obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: onToggleObscure,
                        ),
                      ),
                    ),
                    if (isSignup) ...[
                      const SizedBox(height: 10),
                      PasswordStrengthBar(password: password.text),
                      const SizedBox(height: 12),
                      TextField(
                        controller: confirm,
                        obscureText: obscure,
                        autofillHints: const [AutofillHints.newPassword],
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => onSubmit(),
                        decoration: InputDecoration(
                          labelText: strings.t('Confirm password'),
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                        ),
                      ),
                    ],
                  ],
                  if (mode == AuthMode.login) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => onKeepChanged(!keep),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: keep,
                                      onChanged: onKeepChanged,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        strings.t(
                                          'Keep me signed in on this phone',
                                        ),
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => onModeChanged(AuthMode.recover),
                          child: Text(strings.t('Forgot password?')),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 34),
                      child: Text(
                        strings.t(
                          'Leave this off on a shared or public device.',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  if (message != null) ...[
                    const SizedBox(height: 16),
                    StatusBadge(
                      label: message!,
                      icon: messageOk
                          ? Icons.check_circle_outline_rounded
                          : Icons.error_outline_rounded,
                      tone: messageOk ? StatusTone.success : StatusTone.danger,
                      expanded: true,
                    ),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: busy ? null : onSubmit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: busy
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : Text(actionLabel),
                  ),
                  const SizedBox(height: 14),
                  if (isRecover)
                    TextButton(
                      onPressed: () => onModeChanged(AuthMode.login),
                      child: Text(strings.t('Back to log in')),
                    )
                  else
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        Text(
                          isSignup
                              ? strings.t('Already have an account?')
                              : strings.t('Create account'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        TextButton(
                          onPressed: () => onModeChanged(
                            isSignup ? AuthMode.login : AuthMode.signup,
                          ),
                          style: TextButton.styleFrom(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 40),
                          ),
                          child: Text(
                            isSignup
                                ? strings.t('Log in')
                                : strings.t('Sign up'),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Text(
                    appVersionLabel,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.mode,
    required this.strings,
    required this.onChanged,
  });

  final AuthMode mode;
  final Strings strings;
  final ValueChanged<AuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeChip(
              label: strings.t('Log in'),
              selected: mode == AuthMode.login,
              onTap: () => onChanged(AuthMode.login),
            ),
          ),
          Expanded(
            child: _ModeChip(
              label: strings.t('Sign up'),
              selected: mode == AuthMode.signup,
              onTap: () => onChanged(AuthMode.signup),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? scheme.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color:
                        selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}
