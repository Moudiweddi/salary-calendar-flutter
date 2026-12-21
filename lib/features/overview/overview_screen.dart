import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_locale.dart';
import '../../core/utils/format.dart';
import '../../domain/pay_period.dart';
import '../../domain/payroll.dart';
import '../../state/navigation_controller.dart';
import '../../state/overview_providers.dart';
import '../../state/period_controller.dart';
import '../../shared/period_header.dart';
import 'widgets/animated_amount.dart';
import 'widgets/history_chart.dart';
import 'widgets/kpi_cards.dart';
import 'widgets/leave_bonus_card.dart';
import 'widgets/pay_mix_donut.dart';
import 'widgets/quick_add_card.dart';

/// First screen of the rebuilt app. Every value shown here comes from the
/// original 26th–25th pay-period payroll logic.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(periodProvider);
    final data = ref.watch(salaryDataProvider);
    final calculation = ref.watch(calculationProvider(period));
    final previousCalculation = ref.watch(calculationProvider(period.previous));
    final net = netOf(data, calculation);
    final delta = net - netOf(data, previousCalculation);

    final strings = ref.watch(stringsProvider);
    final language = ref.watch(localeProvider);
    final locale = Localizations.localeOf(context);

    final extra = calculation.ot + calculation.hol;
    final six = ref.watch(lastSixProvider);
    final List<({PayPeriod period, double net})> history = [
      for (final item in six) (period: item.period, net: item.net),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        final gap = wide ? 18.0 : 14.0;

        final details = Column(
          children: [
            HistoryChart(
              strings: strings,
              language: language,
              items: history,
              current: period,
            ),
            SizedBox(height: gap),
            LeaveBonusCard(
              strings: strings,
              period: period,
              calculation: calculation,
              quota: data.quota,
              bonus: calculation.bonus,
            ),
          ],
        );

        final side = QuickAddCard(strings: strings);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            PeriodHeader(
              period: period,
              strings: strings,
              locale: locale,
              onPrevious: () => ref.read(periodProvider.notifier).shift(-1),
              onNext: () => ref.read(periodProvider.notifier).shift(1),
              onToday: () => ref.read(periodProvider.notifier).goToday(),
            ),
            SizedBox(height: gap),
            _HeroCard(
              net: net,
              delta: delta,
              extra: extra,
              bonus: calculation.bonus,
              salary: data.salary,
              strings: strings,
            ),
            SizedBox(height: gap),
            _SectionLabel(
              icon: Icons.insights_rounded,
              label: strings.t('Overview'),
            ),
            const SizedBox(height: 10),
            KpiCards(
              strings: strings,
              salary: data.salary,
              extra: extra,
              deduction: calculation.ded,
              insurance: data.insurance,
            ),
            if (!hasPeriodData(data, period)) ...[
              SizedBox(height: gap),
              _EmptyCard(strings: strings),
            ],
            SizedBox(height: gap),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: details),
                  SizedBox(width: gap),
                  Expanded(flex: 5, child: side),
                ],
              )
            else ...[
              side,
              SizedBox(height: gap),
              details,
            ],
          ],
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.net,
    required this.delta,
    required this.extra,
    required this.bonus,
    required this.salary,
    required this.strings,
  });

  final double net;
  final double delta;
  final double extra;
  final double bonus;
  final double salary;
  final Strings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final note = extra > 0
        ? strings.t('Includes extra pay')
        : strings.t('Base pay only');
    final deltaText =
        '${delta >= 0 ? '+' : '-'}${fmtNumber(delta.abs())} ${strings.t('vs previous period')}';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer,
            scheme.secondaryContainer.withValues(alpha: 0.72),
            scheme.tertiaryContainer.withValues(alpha: 0.55),
          ],
          stops: const [0.0, 0.52, 1.0],
        ),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.16),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.12),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [scheme.primary, scheme.tertiary],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: scheme.primary.withValues(alpha: 0.22),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.account_balance_wallet_rounded,
                              size: 18,
                              color: scheme.onPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              strings.t('Estimated take-home'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      AnimatedAmount(
                        value: net,
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.4,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Pill(
                            label: note,
                            color: scheme.primary,
                            icon: extra > 0
                                ? Icons.trending_up_rounded
                                : Icons.check_circle_outline_rounded,
                          ),
                          _Pill(
                            label: deltaText,
                            color: delta >= 0 ? scheme.tertiary : scheme.error,
                            icon: delta >= 0
                                ? Icons.arrow_outward_rounded
                                : Icons.south_east_rounded,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.10),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 420;
                  final legend = PayMixLegend(
                    base: salary,
                    extra: extra,
                    bonus: bonus,
                    strings: strings,
                  );
                  final donut = PayMixDonut(
                    base: salary,
                    extra: extra,
                    bonus: bonus,
                  );
                  if (stacked) {
                    return Column(
                      children: [donut, const SizedBox(height: 14), legend],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      donut,
                      const SizedBox(width: 20),
                      Expanded(child: legend),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color, required this.icon});

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: scheme.primary),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends ConsumerWidget {
  const _EmptyCard({required this.strings});

  final Strings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.edit_calendar_rounded,
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.t('Nothing logged in this period yet'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    strings.t('Tap below to add overtime, leave or a holiday.'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () {
                      ref.read(navigationProvider.notifier).select(1);
                    },
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text(strings.t('Open calendar')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
