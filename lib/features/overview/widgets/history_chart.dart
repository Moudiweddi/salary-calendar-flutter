import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/i18n/app_locale.dart';
import '../../../core/widgets/app_card.dart';
import '../../../domain/pay_period.dart';

class HistoryChart extends StatelessWidget {
  const HistoryChart({
    super.key,
    required this.strings,
    required this.language,
    required this.items,
    required this.current,
  });

  final Strings strings;
  final AppLanguage language;
  final List<({PayPeriod period, double net})> items;
  final PayPeriod current;

  @override
  Widget build(BuildContext context) {
    final formatter = DateFormat('MMM', language.labelLocale);
    final max = items.fold<double>(0.0, (m, x) => x.net > m ? x.net : m);
    final denominator = max > 0 ? max : 1.0;

    final labels = items
        .map(
          (x) => '${formatter.format(x.period.end)} ${(x.net / 1000).round()}k',
        )
        .join(', ');
    final description = '${strings.t('Last 6 pay periods')}: $labels';

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              title: strings.t('Last 6 pay periods'),
              icon: Icons.bar_chart_rounded,
            ),
            const SizedBox(height: 18),
            Semantics(
              label: description,
              child: SizedBox(
                height: 150,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final item in items)
                      Expanded(
                        child: _Bar(
                          item: item,
                          formatter: formatter,
                          denominator: denominator,
                          isCurrent: item.period == current,
                        ),
                      ),
                  ],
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
    required this.item,
    required this.formatter,
    required this.denominator,
    required this.isCurrent,
  });

  final ({PayPeriod period, double net}) item;
  final DateFormat formatter;
  final double denominator;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ratio = (item.net / denominator).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            '${(item.net / 1000).toStringAsFixed(1)}k',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio < 0.03 ? 0.03 : ratio),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => SizedBox(
              height: 92,
              width: double.infinity,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: value,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? scheme.primary
                          : scheme.primaryContainer,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatter.format(item.period.end),
            style: theme.textTheme.labelSmall?.copyWith(
              color: isCurrent ? scheme.primary : scheme.onSurfaceVariant,
              fontWeight: isCurrent ? FontWeight.w700 : null,
            ),
          ),
        ],
      ),
    );
  }
}
