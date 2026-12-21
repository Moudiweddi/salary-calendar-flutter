import 'day_entry.dart';

/// Extra allowance/deduction entered on the Breakdown screen.
class Adjustment {
  const Adjustment(this.label, this.amount);

  final String label;
  final double amount;

  Map<String, dynamic> toJson() => {'l': label, 'a': amount};

  factory Adjustment.fromJson(Map<String, dynamic> json) => Adjustment(
    (json['l'] as String?) ?? '',
    (json['a'] as num?)?.toDouble() ?? 0,
  );
}

/// The complete persisted payload, equivalent to `S` in the web app.
class SalaryState {
  const SalaryState({
    this.salary = 45000,
    this.insurance = 3229,
    this.quota = 10,
    this.allowance = 0,
    this.tax = 0,
    this.otherDed = 0,
    this.days = const {},
    this.bonus = const {},
    this.adj = const {},
    this.actual = const {},
  });

  static const defaults = SalaryState();

  final double salary;
  final double insurance;
  final double quota;
  final double allowance;
  final double tax;
  final double otherDed;
  final Map<String, DayEntry> days;
  final Map<String, double> bonus;
  final Map<String, List<Adjustment>> adj;
  final Map<String, double> actual;

  SalaryState copyWith({
    double? salary,
    double? insurance,
    double? quota,
    double? allowance,
    double? tax,
    double? otherDed,
    Map<String, DayEntry>? days,
    Map<String, double>? bonus,
    Map<String, List<Adjustment>>? adj,
    Map<String, double>? actual,
  }) {
    return SalaryState(
      salary: salary ?? this.salary,
      insurance: insurance ?? this.insurance,
      quota: quota ?? this.quota,
      allowance: allowance ?? this.allowance,
      tax: tax ?? this.tax,
      otherDed: otherDed ?? this.otherDed,
      days: days ?? this.days,
      bonus: bonus ?? this.bonus,
      adj: adj ?? this.adj,
      actual: actual ?? this.actual,
    );
  }

  Map<String, dynamic> toJson() => {
    'salary': salary,
    'insurance': insurance,
    'quota': quota,
    'allowance': allowance,
    'tax': tax,
    'otherDed': otherDed,
    'days': days.map((k, v) => MapEntry(k, v.toJson())),
    'bonus': bonus,
    'adj': adj.map((k, v) => MapEntry(k, v.map((x) => x.toJson()).toList())),
    'actual': actual,
  };

  factory SalaryState.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    final rawBonus = json['bonus'];
    final rawAdj = json['adj'];
    final rawActual = json['actual'];

    return SalaryState(
      salary: (json['salary'] as num?)?.toDouble() ?? defaults.salary,
      insurance: (json['insurance'] as num?)?.toDouble() ?? defaults.insurance,
      quota: (json['quota'] as num?)?.toDouble() ?? defaults.quota,
      allowance: (json['allowance'] as num?)?.toDouble() ?? 0,
      tax: (json['tax'] as num?)?.toDouble() ?? 0,
      otherDed: (json['otherDed'] as num?)?.toDouble() ?? 0,
      days: rawDays is Map
          ? rawDays.map(
              (k, v) => MapEntry(
                k.toString(),
                v is Map<String, dynamic>
                    ? DayEntry.fromJson(v)
                    : DayEntry.fromJson(Map<String, dynamic>.from(v as Map)),
              ),
            )
          : const {},
      bonus: rawBonus is Map
          ? rawBonus.map(
              (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
            )
          : const {},
      adj: rawAdj is Map
          ? rawAdj.map(
              (k, v) => MapEntry(
                k.toString(),
                (v as List<dynamic>)
                    .whereType<Map<dynamic, dynamic>>()
                    .map(
                      (x) => Adjustment.fromJson(
                        x is Map<String, dynamic>
                            ? x
                            : Map<String, dynamic>.from(x),
                      ),
                    )
                    .toList(),
              ),
            )
          : const {},
      actual: rawActual is Map
          ? rawActual.map(
              (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
            )
          : const {},
    );
  }
}
