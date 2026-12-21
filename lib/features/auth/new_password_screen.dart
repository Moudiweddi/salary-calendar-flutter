import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/i18n/app_locale.dart';
import '../../shared/language_selector.dart';
import '../../shared/password_strength.dart';
import '../../state/auth_controller.dart';

/// Shown after the password-reset link is opened. Supabase restores a recovery
/// session and emits `PASSWORD_RECOVERY`; this is the "step 2" form of the
/// original `recover.html`.
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _message;
  bool _ok = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = ref.read(stringsProvider);
    if (_password.text.length < 6) {
      setState(() {
        _message = strings.t('Password needs at least 6 characters.');
        _ok = false;
      });
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() {
        _message = strings.t('Passwords do not match.');
        _ok = false;
      });
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .setNewPassword(_password.text);
      if (!mounted) return;
      setState(() {
        _message = strings.t('Password changed.');
        _ok = true;
        _busy = false;
      });
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _message = strings.t(e.message);
        _ok = false;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = strings.t('Something went wrong. Try again.');
        _ok = false;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.85),
              scheme.surface,
              scheme.tertiaryContainer.withValues(alpha: 0.45),
            ],
            stops: const [0.0, 0.46, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Align(
                            alignment: AlignmentDirectional.topEnd,
                            child: LanguageSelector(compact: true),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [scheme.primary, scheme.tertiary],
                                ),
                              ),
                              child: Icon(
                                Icons.lock_reset_rounded,
                                size: 34,
                                color: scheme.onPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            strings.t('Choose a new password'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            strings.t('Pick a new password for your account.'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            controller: _password,
                            obscureText: _obscure,
                            autofillHints: const [AutofillHints.newPassword],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: strings.t('New password'),
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                tooltip: strings.t(_obscure ? 'Show' : 'Hide'),
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          PasswordStrengthBar(password: _password.text),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _confirm,
                            obscureText: _obscure,
                            autofillHints: const [AutofillHints.newPassword],
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: strings.t('Confirm new password'),
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                            ),
                          ),
                          if (_message != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _ok
                                    ? scheme.primaryContainer.withValues(
                                        alpha: 0.75,
                                      )
                                    : scheme.errorContainer,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: (_ok ? scheme.primary : scheme.error)
                                      .withValues(alpha: 0.14),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    _ok
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.error_outline_rounded,
                                    size: 18,
                                    color: _ok
                                        ? scheme.onPrimaryContainer
                                        : scheme.onErrorContainer,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _message!,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: _ok
                                                ? scheme.onPrimaryContainer
                                                : scheme.onErrorContainer,
                                            height: 1.35,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          FilledButton(
                            onPressed: _busy ? null : _submit,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(54),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _busy
                                ? SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: scheme.onPrimary,
                                    ),
                                  )
                                : Text(strings.t('Save password')),
                          ),
                          const SizedBox(height: 10),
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
            ),
          ),
        ),
      ),
    );
  }
}
