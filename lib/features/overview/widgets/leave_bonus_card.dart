import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/app_locale.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/utils/format.dart';
import '../../../domain/day_entry.dart';
import '../../../domain/pay_period.dart';
import '../../../domain/payroll.dart';
import '../../../state/overview_providers.dart';
import '../../../state/salary_controller.dart';

class LeaveBonusCard extends StatelessWidget {
  const LeaveBonusCard({
    super.key,
    required this.strings,
    required this.period,
    required this.calculation,
    required this.quota,
    required this.bonus,
  });

  final Strings strings;
  final PayPeriod period;
  final PeriodCalculation calculation;
  final double quota;
  final double bonus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final quotaHours = quota * 8;
    final annual = calculation.annualHours;
    final left = quotaHours - annual > 0 ? quotaHours - annual : 0.0;
    final progress = quotaHours > 0
        ? (annual / quotaHours).clamp(0.0, 1.0)
        : 0.0;

    final leaveText = strings.t(
      '{a} of {q} used, {l} left. Sick: {s}, personal: {p}.',
      {
        'a': fmtLeave(annual),
        'q': fmtLeave(quotaHours),
        'l': fmtLeave(left),
        's': fmtLeave(calculation.counts[DayType.sick] ?? 0),
        'p': fmtLeave(calculation.counts[DayType.personal] ?? 0),
      },
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              title: strings.t('Annual leave'),
              icon: Icons.beach_access_outlined,
            ),
            const SizedBox(height: 12),
            Semantics(
              label: leaveText,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(leaveText, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 550),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(999),
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: scheme.primary,
                      semanticsLabel: strings.t('Annual leave'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              strings.t('Performance bonus this period'),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            BonusField(period: period, strings: strings, value: bonus),
          ],
        ),
      ),
    );
  }
}

/// Commits on Enter or when focus leaves the field, like the original
/// `onchange="setBonus(this.value)"`.
class BonusField extends ConsumerStatefulWidget {
  const BonusField({
    super.key,
    required this.period,
    required this.strings,
    required this.value,
  });

  final PayPeriod period;
  final Strings strings;
  final double value;

  @override
  ConsumerState<BonusField> createState() => _BonusFieldState();
}

class _BonusFieldState extends ConsumerState<BonusField> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.value == 0 ? '' : fmtNumber(widget.value),
    );
    _focus = FocusNode();
    _focus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(BonusField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period ||
        (!_focus.hasFocus && oldWidget.value != widget.value)) {
      _controller.text = widget.value == 0 ? '' : fmtNumber(widget.value);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focus.hasFocus) _commit();
  }

  void _commit() {
    final parsed = double.tryParse(
      _controller.text.replaceAll(RegExp(r'[^0-9.\-]'), ''),
    );
    final value = parsed == null || parsed < 0 ? 0.0 : parsed;
    if (value == (ref.read(salaryDataProvider).bonus[widget.period.key] ?? 0)) {
      return;
    }
    ref.read(salaryControllerProvider.notifier).setBonus(widget.period, value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.strings.t('Bonus updated')),
        duration: const Duration(milliseconds: 1800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
      ],
      onSubmitted: (_) {
        _commit();
        _focus.unfocus();
      },
      decoration: const InputDecoration(
        hintText: 'NT\$ 0',
        prefixIcon: Icon(Icons.currency_exchange_outlined, size: 20),
      ),
    );
  }
}
