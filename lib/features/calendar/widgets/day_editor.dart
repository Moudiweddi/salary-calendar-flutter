import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/app_locale.dart';
import '../../../core/widgets/app_card.dart';
import '../../../domain/day_entry.dart';
import '../../../domain/pay_period.dart';
import '../../../state/salary_controller.dart';
import '../day_visuals.dart';

/// The day editor from the original app, as a side panel on wide screens and
/// as a modal bottom sheet on phones.
class DayEditor extends ConsumerStatefulWidget {
  const DayEditor({
    super.key,
    required this.date,
    required this.strings,
    required this.localeName,
    required this.onDone,
    this.showHandle = false,
    this.autofocus = false,
  });

  final DateTime date;
  final Strings strings;
  final String localeName;
  final VoidCallback onDone;
  final bool showHandle;
  final bool autofocus;

  @override
  ConsumerState<DayEditor> createState() => _DayEditorState();
}

class _DayEditorState extends ConsumerState<DayEditor> {
  late DayType _workType;
  late bool _hasLeave;
  late DayType _leaveType;
  late final TextEditingController _workHours;
  late final TextEditingController _leaveHours;

  bool get _canLeave => _workType == DayType.work || _workType == DayType.ot;

  String get key => PayPeriod.dayKey(widget.date);

  @override
  void initState() {
    super.initState();
    final existing = ref.read(salaryControllerProvider).value?.data.days[key];
    final (workPart, leavePart) = existing?.parts ?? (null, null);

    _workType = workPart?.type ?? DayType.work;
    _hasLeave = leavePart != null;
    _leaveType = leavePart?.type ?? DayType.annual;
    _workHours = TextEditingController(
      text: _formatHours(
        workPart != null && workPart.type.hasHours && workPart.hours > 0
            ? workPart.hours
            : 1,
      ),
    );
    _leaveHours = TextEditingController(
      text: _formatHours(
        leavePart == null ? 8 : DayEntry.leaveHours(leavePart.hours),
      ),
    );
  }

  @override
  void dispose() {
    _workHours.dispose();
    _leaveHours.dispose();
    super.dispose();
  }

  static String _formatHours(double hours) {
    var text = hours.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    return text;
  }

  double _readWorkHours() =>
      _workType.hasHours ? double.tryParse(_workHours.text) ?? 0 : 0;

  double _readLeaveHours() {
    final value = double.tryParse(_leaveHours.text) ?? 0;
    if (value <= 0) return 8;
    return value > 8 ? 8 : value;
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1800),
      ),
    );
  }

  void _workTypeChanged(DayType type) {
    setState(() {
      _workType = type;
      if (!_canLeave) _hasLeave = false;
    });
  }

  void _save() {
    final work = _workType == DayType.work
        ? null
        : DayEntry.work(_workType, _readWorkHours());
    final leave = _hasLeave && _canLeave
        ? EntryPart(_leaveType, _readLeaveHours())
        : null;

    DayEntry? entry;
    if (work != null && leave != null) {
      entry = DayEntry.work(DayType.ot, work.hours, leave: leave);
    } else if (work != null) {
      entry = work;
    } else if (leave != null) {
      entry = DayEntry.leave(leave.type, leave.hours);
    }

    ref.read(salaryControllerProvider.notifier).setDay(key, entry);
    _toast(widget.strings.t('Saved {k}', {'k': key}));
    widget.onDone();
  }

  void _clear() {
    ref.read(salaryControllerProvider.notifier).setDay(key, null);
    _toast(widget.strings.t('Day cleared'));
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = DateFormat.yMMMMEEEEd(widget.localeName).format(widget.date);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, widget.showHandle ? 8 : 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showHandle)
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.edit_calendar_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.strings.t(
                        'Tap a day to mark overtime, rest-day work, leave or a holiday.',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AppLabeledSection(
            title: widget.strings.t('Day type'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<DayType>(
                  initialValue: _workType,
                  autofocus: widget.autofocus,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: widget.strings.t('Day type'),
                    prefixIcon: Icon(iconFor(_workType), size: 20),
                  ),
                  items: [
                    for (final type in workTypeOptions)
                      DropdownMenuItem(
                        value: type,
                        child: Row(
                          children: [
                            Icon(
                              iconFor(type),
                              size: 18,
                              color: type == DayType.work
                                  ? scheme.onSurfaceVariant
                                  : colorFor(type),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(widget.strings.t(type.label))),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) _workTypeChanged(value);
                  },
                ),
                if (_workType.hasHours) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _workHours,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: widget.strings.t('Hours'),
                      prefixIcon: const Icon(Icons.schedule_outlined, size: 20),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppLabeledSection(
            title: widget.strings.t('Leave (optional)'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<DayType?>(
                  initialValue: _hasLeave ? _leaveType : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: widget.strings.t('Leave (optional)'),
                    prefixIcon: const Icon(
                      Icons.beach_access_outlined,
                      size: 20,
                    ),
                  ),
                  items: [
                    DropdownMenuItem<DayType?>(
                      value: null,
                      child: Text(widget.strings.t('No leave')),
                    ),
                    for (final type in leaveTypeOptions)
                      DropdownMenuItem<DayType?>(
                        value: type,
                        child: Row(
                          children: [
                            Icon(
                              iconFor(type),
                              size: 18,
                              color: colorFor(type),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(widget.strings.t(type.label))),
                          ],
                        ),
                      ),
                  ],
                  onChanged: _canLeave
                      ? (value) => setState(() {
                          _hasLeave = value != null;
                          if (value != null) _leaveType = value;
                        })
                      : null,
                ),
                if (!_canLeave)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      widget.strings.t(
                        'Leave can be added to a normal day or a weekday overtime day.',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (_hasLeave && _canLeave) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _leaveHours,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: widget.strings.t('Hours (8 = full day)'),
                      prefixIcon: const Icon(Icons.timelapse_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final hours in [1, 2, 4, 8])
                        ActionChip(
                          label: Text(
                            hours == 8
                                ? widget.strings.t('Full day')
                                : widget.strings.t('{h}h', {'h': '$hours'}),
                          ),
                          onPressed: () =>
                              setState(() => _leaveHours.text = '$hours'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: Text(widget.strings.t('Save day')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _clear,
                  child: Text(widget.strings.t('Clear')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton(
                  onPressed: widget.onDone,
                  child: Text(widget.strings.t('Close')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
