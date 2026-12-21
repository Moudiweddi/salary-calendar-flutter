import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/app_locale.dart';
import '../core/state/theme_controller.dart';
import 'logout.dart';
import 'period_swipe.dart';
import '../state/navigation_controller.dart';
import '../state/period_controller.dart';
import '../state/sync_feedback.dart';
import '../state/year_controller.dart';

const _destinations = <({String key, IconData icon})>[
  (key: 'Overview', icon: Icons.grid_view_rounded),
  (key: 'Calendar', icon: Icons.calendar_month_outlined),
  (key: 'Breakdown', icon: Icons.receipt_long_outlined),
  (key: 'Year', icon: Icons.bar_chart_rounded),
  (key: 'Settings', icon: Icons.settings_outlined),
];

/// Adaptive shell: bottom navigation on phones, rail on tablet/desktop.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.home,
    this.calendar,
    this.breakdown,
    this.year,
    this.settings,
  });

  final Widget home;
  final Widget? calendar;
  final Widget? breakdown;
  final Widget? year;
  final Widget? settings;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool? _railExpanded;

  void _toggleTheme() => ref.read(themeModeProvider.notifier).toggle();

  void _toggleRail(bool currentlyExtended) {
    setState(() => _railExpanded = !currentlyExtended);
  }

  /// Mirrors `go('year')`: entering the Year tab syncs it with the selected
  /// pay-period year while leaving the pay period itself untouched.
  void _selectDestination(int index) {
    ref.read(navigationProvider.notifier).select(index);
    if (index == 3) {
      ref.read(yearProvider.notifier).syncWith(ref.read(periodProvider));
    }
  }

  /// Mirrors the original `shift()`: the Year tab moves its own year, every
  /// other period view moves the shared 26th–25th period.
  void _shift(int delta) {
    if (ref.read(navigationProvider) == 3) {
      ref.read(yearProvider.notifier).shift(delta);
    } else {
      ref.read(periodProvider.notifier).shift(delta);
    }
  }

  Future<void> _logout() => logout(context, ref);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 720;
    final railExtended = !compact && (_railExpanded ?? width >= 1200);
    final theme = Theme.of(context);
    final strings = ref.watch(stringsProvider);
    final language = ref.watch(localeProvider);
    final selected = ref.watch(navigationProvider);
    final saveFailed = ref.watch(localSaveErrorProvider);

    final views = <Widget>[
      widget.home,
      widget.calendar ?? PendingScreen(label: strings.t('Calendar')),
      widget.breakdown ?? PendingScreen(label: strings.t('Breakdown')),
      widget.year ?? PendingScreen(label: strings.t('Year')),
      widget.settings ?? PendingScreen(label: strings.t('Settings')),
    ];

    final scheme = theme.colorScheme;

    return Directionality(
      textDirection: language.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: compact
            ? AppBar(
                titleSpacing: 16,
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 18,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(strings.t('Salary')),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: strings.t('Theme'),
                    icon: Icon(
                      theme.brightness == Brightness.dark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                    ),
                    onPressed: _toggleTheme,
                  ),
                  IconButton(
                    tooltip: strings.t('Log out'),
                    icon: const Icon(Icons.logout_rounded),
                    onPressed: _logout,
                  ),
                  const SizedBox(width: 4),
                ],
              )
            : null,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primaryContainer.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.28 : 0.55,
                ),
                scheme.surface,
                scheme.tertiaryContainer.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.18 : 0.30,
                ),
              ],
              stops: const [0, 0.45, 1],
            ),
          ),
          child: PeriodSwipe(
            enabled: selected != 4,
            rtl: language.isRtl,
            onPrevious: () => _shift(-1),
            onNext: () => _shift(1),
            child: Row(
              children: [
                if (!compact)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            scheme.surfaceContainerLow.withValues(alpha: 0.94),
                            scheme.primaryContainer.withValues(alpha: 0.18),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(alpha: 0.35),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: scheme.primary.withValues(alpha: 0.06),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: NavigationRail(
                        extended: railExtended,
                        minExtendedWidth: 220,
                        selectedIndex: selected,
                        onDestinationSelected: _selectDestination,
                        backgroundColor: Colors.transparent,
                        leading: Padding(
                          padding: const EdgeInsets.only(top: 16, bottom: 20),
                          child: railExtended
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: scheme.primaryContainer,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.account_balance_wallet_rounded,
                                          color: scheme.onPrimaryContainer,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          strings.t('Salary'),
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.account_balance_wallet_rounded,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                        ),
                        trailing: Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  tooltip: strings.t(
                                    railExtended ? 'Collapse' : 'Expand',
                                  ),
                                  icon: Icon(
                                    railExtended
                                        ? Icons.unfold_less_rounded
                                        : Icons.unfold_more_rounded,
                                  ),
                                  onPressed: () => _toggleRail(railExtended),
                                ),
                                IconButton(
                                  tooltip: strings.t('Theme'),
                                  icon: Icon(
                                    theme.brightness == Brightness.dark
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                  ),
                                  onPressed: _toggleTheme,
                                ),
                                IconButton(
                                  tooltip: strings.t('Log out'),
                                  icon: const Icon(Icons.logout_rounded),
                                  onPressed: _logout,
                                ),
                              ],
                            ),
                          ),
                        ),
                        destinations: [
                          for (final d in _destinations)
                            NavigationRailDestination(
                              icon: Icon(d.icon),
                              selectedIcon: Icon(d.icon),
                              label: Text(strings.t(d.key)),
                            ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: SafeArea(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1320),
                        child: Column(
                          children: [
                            if (saveFailed) const LocalSaveWarning(),
                            Expanded(
                              child: IndexedStack(
                                index: selected,
                                children: views,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: compact
            ? NavigationBar(
                selectedIndex: selected,
                onDestinationSelected: _selectDestination,
                destinations: [
                  for (final d in _destinations)
                    NavigationDestination(
                      icon: Icon(d.icon),
                      label: strings.t(d.key),
                    ),
                ],
              )
            : null,
      ),
    );
  }
}

/// Sticky, non-dismissible warning for a failed on-device write. It stays
/// until a later write succeeds so a failed save never looks like "saved".
class LocalSaveWarning extends ConsumerWidget {
  const LocalSaveWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final scheme = Theme.of(context).colorScheme;
    final message = strings.t(
      'Changes could not be saved on this device. Check browser storage settings.',
    );
    return Semantics(
      container: true,
      label: message,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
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
    );
  }
}

class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Opacity(
        opacity: 0.72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.build_outlined, size: 44),
            const SizedBox(height: 12),
            Text(label, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('This screen is next. Overview is ready for review.'),
          ],
        ),
      ),
    );
  }
}
