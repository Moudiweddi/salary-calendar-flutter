import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_locale.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../domain/pay_period.dart';
import '../../domain/payroll.dart';
import '../../domain/salary_state.dart';
import '../../shared/period_header.dart';
import '../../state/overview_providers.dart';
import '../../state/period_controller.dart';
import '../../state/salary_controller.dart';

/// Third screen: the period summary, payslip comparison, extra items and the
/// full calculation trail, all from the original 26th–25th logic.
class BreakdownScreen extends ConsumerStatefulWidget {
  const BreakdownScreen({super.key});

  @override
  ConsumerState<BreakdownScreen> createState() => _BreakdownScreenState();
}

class _BreakdownScreenState extends ConsumerState<BreakdownScreen> {
  late final TextEditingController _actual;
  late final TextEditingController _name;
  late final TextEditingController _amount;
  final _actualFocus = FocusNode();
  PayPeriod? _actualPeriod;

  @override
  void initState() {
    super.initState();
    _actual = TextEditingController();
    _name = TextEditingController();
    _amount = TextEditingController();
    _actualFocus.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _actualFocus.removeListener(_onFocusChange);
    _actualFocus.dispose();
    _actual.dispose();
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_actualFocus.hasFocus) _saveActual();
  }

  /// Mirrors `setActual(v)`: an empty field removes the saved amount.
  void _saveActual() {
    final period = _actualPeriod;
    if (period == null || !mounted) return;
    final text = _actual.text.trim();
    final value = text.isEmpty ? null : double.tryParse(text);
    if (text.isNotEmpty && value == null) return;
    final current = ref.read(salaryDataProvider).actual[period.key];
    if (current == value) return;
    ref.read(salaryControllerProvider.notifier).setActual(period, value);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1800),
      ),
    );
  }

  void _addAdjustment(PayPeriod period, Strings strings) {
    final label = _name.text.trim();
    final amount = double.tryParse(_amount.text.trim().replaceFirst(',', '.'));
    if (label.isEmpty || amount == null) return;
    ref
        .read(salaryControllerProvider.notifier)
        .addAdjustment(period, label, amount);
    _name.clear();
    _amount.clear();
    _toast(strings.t('Saved.'));
  }

  static String _signed(double value) =>
      '${value < 0 ? '-' : '+'}${fmtNumber(value.abs())}';

  @override
  Widget build(BuildContext context) {
    final period = ref.watch(periodProvider);
    final data = ref.watch(salaryDataProvider);
    final calculation = ref.watch(calculationProvider(period));
    final previous = ref.watch(netProvider(period.previous));
    final net = netOf(data, calculation);
    final delta = net - previous;
    final adjustments = data.adj[period.key] ?? const <Adjustment>[];
    final actual = data.actual[period.key];

    final strings = ref.watch(stringsProvider);
    final locale = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_actualPeriod != period) {
      _actualPeriod = period;
      _actual.text = actual?.toString() ?? '';
    } else if (!_actualFocus.hasFocus) {
      final savedText = actual?.toString() ?? '';
      if (_actual.text != savedText) _actual.text = savedText;
    }

    final rows = <({String label, double value})>[
      (label: 'Base (incl. meal)', value: data.salary),
      if (data.allowance != 0) (label: 'Allowance', value: data.allowance),
      if (calculation.ot != 0) (label: 'Overtime', value: calculation.ot),
      if (calculation.hol != 0) (label: 'Holiday work', value: calculation.hol),
      if (calculation.bonus != 0)
        (label: 'Performance bonus', value: calculation.bonus),
      for (final item in adjustments) (label: item.label, value: item.amount),
      if (calculation.ded != 0)
        (label: 'Leave deduction', value: -calculation.ded),
      if (data.insurance != 0) (label: 'Insurance', value: -data.insurance),
      if (data.tax != 0) (label: 'Income tax', value: -data.tax),
      if (data.otherDed != 0) (label: 'Other deduction', value: -data.otherDed),
    ];

    String? difference;
    Color? differenceColor;
    IconData? differenceIcon;
    if (actual != null) {
      final diff = actual - net;
      if (diff.abs() < 1) {
        difference = strings.t('Matches the estimate');
        differenceColor = scheme.primary;
        differenceIcon = Icons.check_circle_outline_rounded;
      } else if (diff > 0) {
        difference = strings.t('Payslip is {d} higher than the estimate', {
          'd': fmtMoney(diff),
        });
        differenceColor = scheme.tertiary;
        differenceIcon = Icons.arrow_upward_rounded;
      } else {
        difference = strings.t('Payslip is {d} lower than the estimate', {
          'd': fmtMoney(-diff),
        });
        differenceColor = scheme.error;
        differenceIcon = Icons.arrow_downward_rounded;
      }
    }

    final summary = AppSectionCard(
      title: strings.t('Summary'),
      icon: Icons.receipt_long_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.t(rows[i].label),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _signed(rows[i].value),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: rows[i].value < 0 ? scheme.error : scheme.tertiary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (i != rows.length - 1)
              Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.12)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.t('Estimated take-home'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      fmtMoney(net),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        delta >= 0
                            ? Icons.trending_up_rounded
                            : Icons.trending_down_rounded,
                        size: 16,
                        color: delta >= 0 ? scheme.tertiary : scheme.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          strings.t('vs previous period: {d}', {
                            'd':
                                '${delta >= 0 ? '+' : '-'}${fmtNumber(delta.abs())}',
                          }),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final payslip = AppSectionCard(
      title: strings.t('Check against your payslip'),
      icon: Icons.fact_check_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _actual,
            focusNode: _actualFocus,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onSubmitted: (_) => _saveActual(),
            decoration: InputDecoration(
              labelText: strings.t('Amount you actually received (NT\$)'),
              prefixIcon: const Icon(Icons.payments_outlined, size: 20),
            ),
          ),
          if (difference != null &&
              differenceColor != null &&
              differenceIcon != null) ...[
            const SizedBox(height: 12),
            StatusBadge(
              label: difference,
              icon: differenceIcon,
              color: differenceColor,
              expanded: true,
            ),
          ],
        ],
      ),
    );

    final extras = AppSectionCard(
      title: strings.t('Extra items this period'),
      icon: Icons.playlist_add_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.t(
              'Add allowances or deductions that are not in the settings. Use a minus sign for deductions.',
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < adjustments.length; i++)
            Container(
              margin: EdgeInsets.only(top: i == 0 ? 0 : 8),
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.24),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      adjustments[i].label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _signed(adjustments[i].amount),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: adjustments[i].amount < 0
                          ? scheme.error
                          : scheme.tertiary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    tooltip: strings.t('Remove'),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => ref
                        .read(salaryControllerProvider.notifier)
                        .removeAdjustment(period, i),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: TextField(
                  controller: _name,
                  decoration: InputDecoration(labelText: strings.t('Name')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(labelText: strings.t('Amount')),
                  onSubmitted: (_) => _addAdjustment(period, strings),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: IconButton.filledTonal(
                  tooltip: strings.t('Add'),
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => _addAdjustment(period, strings),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final rules = <String>[
      'Weekday overtime: first 2h ×1.34, next 2h ×1.67, beyond 4h ×2.67.',
      'Rest-day work: first 2h ×1.34, hours 3 to 8 ×1.67, beyond 8h ×2.67.',
      'Holiday work: one extra day’s wage plus overtime beyond 8h.',
      'Personal leave deducts salary ÷ 30; sick leave deducts half a day (check against your slip).',
      'Leave is counted by the hour: 1 hour = salary ÷ 30 ÷ 8 (sick leave half of that, annual leave no deduction).',
      'Each pay period runs from the 26th to the 25th. Income tax is not included, so totals are estimates.',
    ];

    final calculationCard = AppSectionCard(
      title: strings.t('How this period is calculated'),
      icon: Icons.calculate_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (calculation.lines.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                strings.t('No overtime or leave in this pay period.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final line in calculation.lines)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.label,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (line.text.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              line.text,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      line.amount > 0
                          ? '+${fmtNumber(line.amount)}'
                          : line.deduction > 0
                          ? '-${fmtNumber(line.deduction)}'
                          : '–',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: line.deduction > 0
                            ? scheme.error
                            : scheme.tertiary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 10),
          Text(
            strings.t(
              'Hourly rate = monthly salary ÷ days in the month the work was done ÷ 8: NT\$ {a} in a 30-day month, NT\$ {b} in a 31-day month.',
              {
                'a': (data.salary / 30 / 8).toStringAsFixed(2),
                'b': (data.salary / 31 / 8).toStringAsFixed(2),
              },
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            strings.t('Rules used'),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          for (final rule in rules)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.only(top: 7),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      strings.t(rule),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );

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
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final content = <Widget>[
              summary,
              const SizedBox(height: 14),
              payslip,
              const SizedBox(height: 14),
              extras,
            ];
            if (constraints.maxWidth >= 1100) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: content,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: calculationCard),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...content,
                const SizedBox(height: 14),
                calculationCard,
              ],
            );
          },
        ),
      ],
    );
  }
}
