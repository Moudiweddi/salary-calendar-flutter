/// Day types from the original app. `id` matches the stored `t` value.
enum DayType {
  work,
  ot,
  restwork,
  holwork,
  annual,
  sick,
  personal,
  holiday,
  off,
}

extension DayTypeX on DayType {
  String get id => name;

  String get label => switch (this) {
    DayType.work => 'Normal work',
    DayType.ot => 'Weekday overtime',
    DayType.restwork => 'Saturday / rest-day work',
    DayType.holwork => 'Work on national holiday',
    DayType.annual => 'Annual leave (特休)',
    DayType.sick => 'Sick leave (病假)',
    DayType.personal => 'Personal leave (事假)',
    DayType.holiday => 'National holiday (paid)',
    DayType.off => 'Day off',
  };

  /// Cosmetic ARGB value from the original TYPES table.
  int get argb => switch (this) {
    DayType.work => 0xFF94A3B8,
    DayType.ot => 0xFFF59E0B,
    DayType.restwork => 0xFF8B5CF6,
    DayType.holwork => 0xFF06B6D4,
    DayType.annual => 0xFF10B981,
    DayType.sick => 0xFFEF4444,
    DayType.personal => 0xFF64748B,
    DayType.holiday => 0xFF0EA5E9,
    DayType.off => 0xFFCBD5E1,
  };

  bool get isLeave => switch (this) {
    DayType.annual || DayType.sick || DayType.personal => true,
    _ => false,
  };

  bool get hasHours => switch (this) {
    DayType.ot || DayType.restwork || DayType.holwork => true,
    DayType.annual || DayType.sick || DayType.personal => true,
    _ => false,
  };

  bool get showIcon => this != DayType.work;

  static DayType fromId(String id) =>
      DayType.values.firstWhere((e) => e.id == id, orElse: () => DayType.work);
}

/// One payable/leave part of a day.
class EntryPart {
  const EntryPart(this.type, this.hours);

  final DayType type;
  final double hours;

  Map<String, dynamic> toJson() => {'t': type.id, 'h': hours};

  factory EntryPart.fromJson(Map<String, dynamic> json) => EntryPart(
    DayTypeX.fromId((json['t'] as String?) ?? 'work'),
    (json['h'] as num?)?.toDouble() ?? 0,
  );
}

/// A calendar day. Either a leave-only entry `{t, h}` or a work entry with an
/// optional leave part `{t, h, l:{t, h}}`, exactly like the web app.
class DayEntry {
  const DayEntry._(this.work, this.hours, this.leave);

  factory DayEntry.work(DayType type, double hours, {EntryPart? leave}) {
    assert(!type.isLeave, 'Use DayEntry.leave for leave-only days.');
    return DayEntry._(type, hours, leave);
  }

  factory DayEntry.leave(DayType type, double hours) {
    assert(type.isLeave, 'Leave-only days need a leave type.');
    return DayEntry._(type, hours, null);
  }

  final DayType work;
  final double hours;
  final EntryPart? leave;

  bool get isLeaveOnly => work.isLeave;

  /// Mirrors the original `partsOf(e)`: `(workPart, leavePart)`.
  (EntryPart?, EntryPart?) get parts {
    if (isLeaveOnly) return (null, EntryPart(work, leaveHours(hours)));
    return (
      EntryPart(work, hours),
      leave == null ? null : EntryPart(leave!.type, leaveHours(leave!.hours)),
    );
  }

  /// Mirrors `leaveH(v)`: legacy `h:0` counts as a full 8-hour day.
  static double leaveHours(num? value) {
    final h = value?.toDouble() ?? 0;
    return h > 0 ? (h > 8 ? 8 : h) : 8;
  }

  /// Mirrors `mergeEntry(old, ty, hrs)`.
  static DayEntry merge(DayEntry? old, DayType type, double rawHours) {
    final (workPart, leavePart) = old?.parts ?? (null, null);
    if (type.isLeave) {
      final hours = leaveHours(rawHours);
      if (workPart?.type == DayType.ot) {
        return DayEntry.work(
          DayType.ot,
          workPart!.hours,
          leave: EntryPart(type, hours),
        );
      }
      return DayEntry.leave(type, hours);
    }
    if (type == DayType.ot && leavePart != null) {
      return DayEntry.work(DayType.ot, rawHours, leave: leavePart);
    }
    return DayEntry.work(type, rawHours);
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{'t': work.id, 'h': hours};
    if (leave != null) json['l'] = leave!.toJson();
    return json;
  }

  factory DayEntry.fromJson(Map<String, dynamic> json) {
    final work = DayTypeX.fromId((json['t'] as String?) ?? 'work');
    final hours = (json['h'] as num?)?.toDouble() ?? 0;
    final rawLeave = json['l'];
    if (rawLeave is Map<String, dynamic>) {
      return DayEntry.work(work, hours, leave: EntryPart.fromJson(rawLeave));
    }
    if (work.isLeave) return DayEntry.leave(work, hours);
    return DayEntry.work(work, hours);
  }
}
