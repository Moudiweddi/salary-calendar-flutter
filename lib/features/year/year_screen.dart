import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/i18n/app_locale.dart';
import '../../core/utils/format.dart';
import '../../domain/pay_period.dart';
import '../../domain/payroll.dart';
import '../../state/overview_providers.dart';
import '../../state/year_controller.dart';

/// Fourth screen: annual totals and the two monthly bar charts. The inclusion
/// rule and current-month highlight mirror `renderYear()` in the web app.
class YearScreen extends ConsumerWidget {
  const YearScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = ref.watch(yearProvider);
    final data = ref.watch(salaryDataProvider);
    final strings = ref.watch(stringsProvider);
    final language = ref.watch(localeProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = PayPeriod.current();

    final items = <_MonthItem>[];
    var totalNet = 0.0;
    var totalExtra = 0.0;
    var totalBonus = 0.0;
    var monthsWithData = 0;

    for (var month = 1; month <= 12; month++) {
      final period = PayPeriod(year, month);
      final calculation = calculatePeriod(data, period);
      final net = netOf(data, calculation);
      final extra = calculation.ot + calculation.hol;
      final hasData =
          hasPeriodData(data, period) ||
          (period.end.isBefore(current.end) && period != current);

      if (hasData) {
        totalNet += net;
        totalExtra += extra;
        totalBonus += calculation.bonus;
        monthsWithData++;
      }

      items.add(
        _MonthItem(
          label: DateFormat(
            'MMM',
            language.labelLocale,
          ).format(DateTime(year, month)),
          net: hasData ? net : 0,
          extra: hasData ? extra : 0,
          isCurrent: current.year == year && current.month == month,
        ),
      );
    }

    final average = monthsWithData == 0 ? 0.0 : totalNet / monthsWithData;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _YearHeader(
            year: year,
            strings: strings,
            isCurrent: year == current.year,
            onPrevious: () => ref.read(yearProvider.notifier).shift(-1),
            onNext: () => ref.read(yearProvider.notifier).shift(1),
            onToday: () => ref.read(yearProvider.notifier).goCurrent(),
          ),
          const SizedBox(height: 14),
          _YearKpis(
            strings: strings,
            totalNet: totalNet,
            average: average,
            totalExtra: totalExtra,
            totalBonus: totalBonus,
            monthsWithData: monthsWithData,
          ),
          const SizedBox(height: 14),
          _MonthChart(
            title: 'Take-home per month',
            subtitle: strings.t('Annual overview'),
            icon: Icons.account_balance_wallet_outlined,
            color: scheme.primary,
            strings: strings,
            bars: [
              for (final item in items)
                (label: item.label, value: item.net, isCurrent: item.isCurrent),
            ],
          ),
          const SizedBox(height: 14),
          _MonthChart(
            title: 'Overtime and holiday pay per month',
            subtitle: strings.t('Overtime + holiday'),
            icon: Icons.trending_up_rounded,
            color: scheme.tertiary,
            strings: strings,
            bars: [
              for (final item in items)
                (
                  label: item.label,
                  value: item.extra,
                  isCurrent: item.isCurrent,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthItem {
  const _MonthItem({
    required this.label,
    required this.net,
    required this.extra,
    required this.isCurrent,
  });

  final String label;
  final double net;
  final double extra;
  final bool isCurrent;
}

class _YearHeader extends StatelessWidget {
  const _YearHeader({
    required this.year,
    required this.strings,
    required this.isCurrent,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final int year;
  final Strings strings;
  final bool isCurrent;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer.withValues(alpha: 0.55),
            scheme.surfaceContainerLow.withValues(alpha: 0.96),
            scheme.secondaryContainer.withValues(alpha: 0.30),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: strings.t('Previous year'),
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: onPrevious,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  strings.t('Annual overview'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$year',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                if (!isCurrent)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: TextButton.icon(
                      onPressed: onToday,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.today_rounded, size: 16),
                      label: Text(strings.t('Today')),
                    ),
                  ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: strings.t('Next year'),
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _YearKpis extends StatelessWidget {
  const _YearKpis({
    required this.strings,
    required this.totalNet,
    required this.average,
    required this.totalExtra,
    required this.totalBonus,
    required this.monthsWithData,
  });

  final Strings strings;
  final double totalNet;
  final double average;
  final double totalExtra;
  final double totalBonus;
  final int monthsWithData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final values = <({String label, double value, IconData icon, Color color})>[
      (
        label: 'Total take-home',
        value: totalNet,
        icon: Icons.account_balance_wallet_outlined,
        color: scheme.primary,
      ),
      (
        label: 'Average per month',
        value: average,
        icon: Icons.insights_rounded,
        color: scheme.secondary,
      ),
      (
        label: 'Total extra pay',
        value: totalExtra,
        icon: Icons.trending_up_rounded,
        color: scheme.tertiary,
      ),
      (
        label: 'Total bonus',
        value: totalBonus,
        icon: Icons.workspace_premium_outlined,
        color: scheme.primary,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            monthsWithData == 0
                ? strings.t('Annual overview')
                : '${strings.t('Annual overview')} · $monthsWithData/12',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 920
                ? 4
                : constraints.maxWidth >= 520
                ? 2
                : 1;
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: columns == 4 ? 2.15 : 2.35,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                for (final value in values)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          value.color.withValues(alpha: 0.10),
                          scheme.surfaceContainerLow,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: value.color.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: value.color.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                value.icon,
                                size: 16,
                                color: value.color,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                strings.t(value.label),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            fmtMoney(value.value),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MonthChart extends StatelessWidget {
  const _MonthChart({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.strings,
    required this.bars,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Strings strings;
  final List<({String label, double value, bool isCurrent})> bars;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final translatedTitle = strings.t(title);
    final max = bars.fold<double>(
      1,
      (previous, bar) => bar.value > previous ? bar.value : previous,
    );
    final total = bars.fold<double>(0, (sum, bar) => sum + bar.value);
    final semanticsLabel =
        '$translatedTitle: ${bars.map((bar) => "${bar.label} ${bar.value == 0 ? '0' : '${(bar.value / 1000).round()}k'}").join(', ')}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.22),
                        color.withValues(alpha: 0.10),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.12)),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        translatedTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: color.withValues(alpha: 0.14)),
                  ),
                  child: Text(
                    fmtMoney(total),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Semantics(
              label: semanticsLabel,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        color.withValues(alpha: 0.10),
                        scheme.surfaceContainerHighest.withValues(alpha: 0.16),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.25),
                    ),
                  ),
                  child: SizedBox(
                    height: 150,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final bar in bars)
                          Expanded(
                            child: _Bar(
                              label: bar.label,
                              value: bar.value,
                              max: max,
                              isCurrent: bar.isCurrent,
                              color: color,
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
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.value,
    required this.max,
    required this.isCurrent,
    required this.color,
  });

  final String label;
  final double value;
  final double max;
  final bool isCurrent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final percentage = value == 0
        ? 0.0
        : (value / max * 100).clamp(4.0, 100.0).toDouble();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          SizedBox(
            height: 16,
            child: Text(
              value == 0 ? '' : '${(value / 1000).round()}k',
              style: theme.textTheme.labelSmall?.copyWith(
                color: isCurrent ? color : scheme.onSurfaceVariant,
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                fontSize: 9.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                width: double.infinity,
                height: (92 * percentage / 100).clamp(4.0, 92.0),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: isCurrent
                        ? [color.withValues(alpha: 0.72), color]
                        : [
                            color.withValues(alpha: 0.20),
                            color.withValues(alpha: 0.48),
                          ],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.18),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 18,
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isCurrent ? color : scheme.onSurfaceVariant,
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
