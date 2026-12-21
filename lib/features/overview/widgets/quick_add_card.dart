import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/i18n/app_locale.dart';
import '../../../core/widgets/app_card.dart';
import '../../../domain/day_entry.dart';
import '../../../domain/pay_period.dart';
import '../../../state/period_controller.dart';
import '../../../state/salary_controller.dart';

const _quickTypes = <DayType>[
  DayType.ot,
  DayType.restwork,
  DayType.holwork,
  DayType.annual,
  DayType.sick,
  DayType.personal,
  DayType.holiday,
  DayType.off,
];

/// Quick add card: mirrors `fillQuick`, `qtUi` and `quickAdd` from the web app.
class QuickAddCard extends ConsumerStatefulWidget {
  const QuickAddCard({super.key, required this.strings});

  final Strings strings;

  @override
  ConsumerState<QuickAddCard> createState() => _QuickAddCardState();
}

class _QuickAddCardState extends ConsumerState<QuickAddCard> {
  DateTime _date = DateTime.now();
  DayType _type = DayType.ot;
  late final TextEditingController _hours;

  @override
  void initState() {
    super.initState();
    _hours = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _hours.dispose();
    super.dispose();
  }

  void _typeChanged(DayType value) {
    setState(() {
      _type = value;
      if (value.isLeave) {
        _hours.text = '8';
      } else if (_hours.text == '8') {
        _hours.text = '1';
      }
    });
  }

  /// Mirrors `readH(ty,'qh')`: leave clamps to 1–8 with 0 meaning a full day.
  double _readHours() {
    final value = double.tryParse(_hours.text) ?? 0;
    if (_type.isLeave) {
      if (value <= 0) return 8;
      return value > 8 ? 8 : value;
    }
    return _type.hasHours ? value : 0;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: Localizations.localeOf(context),
      helpText: widget.strings.t('Quick add'),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  void _add() {
    final key = PayPeriod.dayKey(_date);
    ref
        .read(salaryControllerProvider.notifier)
        .addDay(date: _date, type: _type, hours: _readHours());
    ref.read(periodProvider.notifier).set(PayPeriod.fromDateKey(key));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.strings.t('Saved {k}', {'k': key})),
        duration: const Duration(milliseconds: 1800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateLabel = DateFormat('yyyy-MM-dd').format(_date);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              title: widget.strings.t('Quick add'),
              icon: Icons.add_circle_outline_rounded,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(dateLabel),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<DayType>(
              initialValue: _type,
              decoration: InputDecoration(
                labelText: widget.strings.t('Day type'),
              ),
              items: [
                for (final type in _quickTypes)
                  DropdownMenuItem(
                    value: type,
                    child: Text(widget.strings.t(type.label)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) _typeChanged(value);
              },
            ),
            if (_type.hasHours) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 112,
                    child: TextField(
                      controller: _hours,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        labelText: widget.strings.t('Hours'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _add,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(widget.strings.t('Add')),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(64, 52),
                      ),
                    ),
                  ),
                ],
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: FilledButton.icon(
                  onPressed: _add,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(widget.strings.t('Add')),
                ),
              ),
            if (_type.isLeave)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  widget.strings.t(
                    'Leave is counted in hours: 8 = a full day.',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
