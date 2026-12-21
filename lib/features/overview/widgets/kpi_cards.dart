import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_locale.dart';
import '../../../core/utils/format.dart';

class _Kpi {
  const _Kpi({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.toned,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool toned;
}

/// The four summary tiles from the original overview.
class KpiCards extends StatelessWidget {
  const KpiCards({
    super.key,
    required this.strings,
    required this.salary,
    required this.extra,
    required this.deduction,
    required this.insurance,
  });

  final Strings strings;
  final double salary;
  final double extra;
  final double deduction;
  final double insurance;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cards = <_Kpi>[
      _Kpi(
        label: strings.t('Base (incl. meal)'),
        value: fmtMoney(salary),
        icon: Icons.account_balance_wallet_outlined,
        color: scheme.primary,
        toned: false,
      ),
      _Kpi(
        label: strings.t('Overtime + holiday'),
        value: '+${fmtNumber(extra)}',
        icon: Icons.trending_up_rounded,
        color: scheme.tertiary,
        toned: true,
      ),
      _Kpi(
        label: strings.t('Leave deduction'),
        value: '-${fmtNumber(deduction)}',
        icon: Icons.remove_circle_outline,
        color: scheme.error,
        toned: true,
      ),
      _Kpi(
        label: strings.t('Insurance'),
        value: '-${fmtNumber(insurance)}',
        icon: Icons.shield_outlined,
        color: scheme.error,
        toned: true,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 350
            ? 2
            : 1;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          primary: false,
          childAspectRatio: 2.5,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [for (final card in cards) _KpiCard(kpi: card)],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.kpi});

  final _Kpi kpi;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              kpi.color.withValues(alpha: kpi.toned ? 0.14 : 0.18),
              scheme.surfaceContainerLow.withValues(alpha: 0.0),
            ],
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: kpi.color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kpi.color.withValues(alpha: 0.10)),
              ),
              child: Icon(kpi.icon, size: 18, color: kpi.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    kpi.label,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    kpi.value,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: kpi.toned ? kpi.color : scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
