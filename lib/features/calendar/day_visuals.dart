import 'package:material_ui/material_ui.dart';

import '../../domain/day_entry.dart';

/// Icons and colors that mirror the original TYPES table.
IconData iconFor(DayType type) => switch (type) {
  DayType.work => Icons.circle_outlined,
  DayType.ot => Icons.schedule_outlined,
  DayType.restwork => Icons.work_outline,
  DayType.holwork => Icons.celebration_outlined,
  DayType.annual => Icons.beach_access_outlined,
  DayType.sick => Icons.medical_services_outlined,
  DayType.personal => Icons.person_off_outlined,
  DayType.holiday => Icons.event_available_outlined,
  DayType.off => Icons.event_busy_outlined,
};

Color colorFor(DayType type) => Color(type.argb);

/// Types that show an icon on a calendar day, same order as the original.
const legendTypes = <DayType>[
  DayType.ot,
  DayType.restwork,
  DayType.holwork,
  DayType.annual,
  DayType.sick,
  DayType.personal,
  DayType.holiday,
  DayType.off,
];

const workTypeOptions = <DayType>[
  DayType.work,
  DayType.ot,
  DayType.restwork,
  DayType.holwork,
  DayType.holiday,
  DayType.off,
];

const leaveTypeOptions = <DayType>[
  DayType.annual,
  DayType.sick,
  DayType.personal,
];

String _trim(double value) {
  var text = value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text;
}

String _leaveText(double rawHours) {
  final hours = DayEntry.leaveHours(rawHours);
  return hours < 8 ? '${_trim(hours)}h' : '';
}

/// Hour label for a single part, used in accessibility labels.
String partHoursLabel(EntryPart part) {
  if (part.type.isLeave) return _leaveText(part.hours);
  if (!part.type.hasHours) return '';
  return '${_trim(part.hours)}h';
}

/// Mirrors the original `showH`: full leave days show no hour label, while a
/// day with both a work and a leave part always shows the leave hours.
String shortHours(DayEntry? entry) {
  if (entry == null) return '';
  if (entry.isLeaveOnly) return _leaveText(entry.hours);

  final (workPart, leavePart) = entry.parts;
  final work = workPart == null || !workPart.type.hasHours
      ? ''
      : '${_trim(workPart.hours)}h';
  if (leavePart == null) return work;

  final leave = '${_trim(DayEntry.leaveHours(leavePart.hours))}h';
  return work.isEmpty ? leave : '$work+$leave';
}
