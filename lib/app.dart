import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/i18n/app_locale.dart';
import 'core/state/accent_controller.dart';
import 'core/state/theme_controller.dart';
import 'core/theme/app_theme.dart';
import 'data/cloud_service.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/new_password_screen.dart';
import 'features/breakdown/breakdown_screen.dart';
import 'features/calendar/calendar_screen.dart';
import 'features/overview/overview_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/year/year_screen.dart';
import 'shared/app_shell.dart';
import 'shared/auto_lock.dart';
import 'shared/sync_feedback.dart';
import 'state/auth_controller.dart';
import 'state/salary_controller.dart';

/// Root widget. Material 3 light/dark themes and the app language are driven
/// by Riverpod; the auth gate keeps the app local-only in widget tests.
class SalaryCalendarApp extends ConsumerWidget {
  const SalaryCalendarApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final language = ref.watch(localeProvider);
    final accent = ref.watch(accentProvider);
    final auth = ref.watch(authControllerProvider);
    final recovering = ref.watch(recoveryProvider);
    final localOnly = !ref.watch(cloudServiceProvider).isConfigured;
    final initError = ref.watch(supabaseInitErrorProvider);

    return MaterialApp(
      title: 'Salary Calendar',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(seed: accent),
      darkTheme: AppTheme.dark(seed: accent),
      themeMode: themeMode,
      locale: language.locale,
      supportedLocales: [for (final value in AppLanguage.values) value.locale],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: SyncFeedback(
        child: AutoLock(
          child: Column(
            children: [
              if (initError != null) const CloudInitWarning(),
              Expanded(child: _home(ref, localOnly, recovering, auth)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _home(
    WidgetRef ref,
    bool localOnly,
    bool recovering,
    AsyncValue<AuthInfo?> auth,
  ) {
    final strings = ref.read(stringsProvider);
    // Narrow selection: a salary edit must not rebuild the root shell.
    final salaryStatus = ref.watch(
      salaryControllerProvider.select(
        (state) => (loading: state.isLoading, error: state.hasError),
      ),
    );

    Widget gate(Widget child) {
      if (salaryStatus.loading) {
        return _MessagePane(
          icon: Icons.hourglass_top_rounded,
          message: strings.t('Loading your data. Please wait.'),
        );
      }
      if (salaryStatus.error) {
        return _MessagePane(
          icon: Icons.cloud_off_rounded,
          message: strings.t('Something went wrong. Try again.'),
          actionLabel: strings.t('Try again'),
          onAction: () => ref.invalidate(salaryControllerProvider),
        );
      }
      return child;
    }

    if (localOnly) return gate(_shell());
    if (recovering) return const NewPasswordScreen();
    if (auth.hasError) {
      return _MessagePane(
        icon: Icons.sync_problem_rounded,
        message: strings.t('Something went wrong. Try again.'),
        actionLabel: strings.t('Try again'),
        onAction: () => ref.invalidate(authControllerProvider),
      );
    }
    if (auth.isLoading) {
      return _MessagePane(
        icon: Icons.hourglass_top_rounded,
        message: strings.t('Loading your data. Please wait.'),
      );
    }
    if (auth.value == null) return const AuthScreen();
    return gate(_shell());
  }

  Widget _shell() => const AppShell(
    home: OverviewScreen(),
    calendar: CalendarScreen(),
    breakdown: BreakdownScreen(),
    year: YearScreen(),
    settings: SettingsScreen(),
  );
}

/// Shared loading / error pane so failures are never hidden behind default data.
class _MessagePane extends StatelessWidget {
  const _MessagePane({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.45),
              scheme.surface,
              scheme.secondaryContainer.withValues(alpha: 0.25),
            ],
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          icon,
                          size: 34,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: scheme.onSurface,
                          height: 1.45,
                        ),
                      ),
                      if (actionLabel != null && onAction != null) ...[
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: onAction,
                          child: Text(actionLabel!),
                        ),
                      ],
                    ],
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

/// Non-blocking banner shown when Supabase could not initialize. The app keeps
/// working from the on-device copy; reloading retries initialization.
class CloudInitWarning extends ConsumerWidget {
  const CloudInitWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final scheme = Theme.of(context).colorScheme;
    final message = strings.t(
      'Cloud sync could not start. Your data stays on this device; reload to try again.',
    );
    return Semantics(
      container: true,
      label: message,
      child: Material(
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.cloud_off_rounded, color: scheme.onErrorContainer),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
