/// A pay period labelled by its ending month: 26th of the previous month
/// through the 25th of [month]. Mirrors `periodDays(y, m)` from the web app.
class PayPeriod {
  const PayPeriod(this.year, this.month)
    : assert(month >= 1 && month <= 12, 'month must be 1..12');

  final int year;
  final int month;

  factory PayPeriod.current([DateTime? now]) {
    final d = now ?? DateTime.now();
    if (d.day >= 26) {
      return d.month == 12
          ? PayPeriod(d.year + 1, 1)
          : PayPeriod(d.year, d.month + 1);
    }
    return PayPeriod(d.year, d.month);
  }

  factory PayPeriod.fromDateKey(String key) {
    final parts = key.split('-');
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final d = int.parse(parts[2]);
    return d >= 26
        ? (m == 12 ? PayPeriod(y + 1, 1) : PayPeriod(y, m + 1))
        : PayPeriod(y, m);
  }

  DateTime get start => DateTime(year, month - 1, 26);
  DateTime get end => DateTime(year, month, 25);

  List<DateTime> get days {
    final out = <DateTime>[];
    var d = start;
    while (!d.isAfter(end)) {
      out.add(d);
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return out;
  }

  String get key => '$year-${month.toString().padLeft(2, '0')}';

  PayPeriod get previous =>
      month == 1 ? PayPeriod(year - 1, 12) : PayPeriod(year, month - 1);

  PayPeriod get next =>
      month == 12 ? PayPeriod(year + 1, 1) : PayPeriod(year, month + 1);

  PayPeriod offset(int n) {
    var p = this;
    if (n >= 0) {
      for (var i = 0; i < n; i++) {
        p = p.next;
      }
    } else {
      for (var i = 0; i < -n; i++) {
        p = p.previous;
      }
    }
    return p;
  }

  bool get isCurrent => this == PayPeriod.current();

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is PayPeriod && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => 'PayPeriod($key)';
}
