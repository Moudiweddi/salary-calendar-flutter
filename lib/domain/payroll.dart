import 'package:intl/intl.dart';

import 'day_entry.dart';
import 'pay_period.dart';
import 'salary_state.dart';

class Tier {
  const Tier(this.cap, this.multiplier);

  final double cap;
  final double multiplier;
}

/// WK = [[2,1.34],[4,1.67],[Infinity,2.67]]
const weekdayTiers = <Tier>[
  Tier(2, 1.34),
  Tier(4, 1.67),
  Tier(double.infinity, 2.67),
];

/// RT = [[2,1.34],[8,1.67],[Infinity,2.67]]
const restDayTiers = <Tier>[
  Tier(2, 1.34),
  Tier(8, 1.67),
  Tier(double.infinity, 2.67),
];

final _nf = NumberFormat.decimalPattern('en_US');
String _money(num v) => _nf.format(v.round());

({double amount, List<String> parts}) tierPay(
  double hours,
  double rate,
  List<Tier> tiers,
) {
  var remaining = hours;
  var previousCap = 0.0;
  var amount = 0.0;
  final parts = <String>[];

  for (final tier in tiers) {
    if (remaining <= 0) break;
    final take = remaining < tier.cap - previousCap
        ? remaining
        : tier.cap - previousCap;
    final value = take * tier.multiplier * rate;
    amount += value;
    parts.add('${_trim(take)}h×${tier.multiplier}=${_money(value)}');
    remaining -= take;
    previousCap = tier.cap;
  }
  return (amount: amount, parts: parts);
}

String _trim(double v) {
  var s = v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  return s;
}

({double amount, double deduction, String text}) dayCalc(
  EntryPart part,
  int dim,
  double salary,
) {
  final rate = salary / dim / 8;
  final wage = salary / dim;
  final w30 = salary / 30;
  final h = part.hours;

  switch (part.type) {
    case DayType.ot:
      final r = tierPay(h, rate, weekdayTiers);
      return (
        amount: r.amount,
        deduction: 0,
        text: 'Weekday overtime ${_trim(h)}h: ${r.parts.join(' + ')}',
      );
    case DayType.restwork:
      final r = tierPay(h, rate, restDayTiers);
      return (
        amount: r.amount,
        deduction: 0,
        text: 'Rest-day work ${_trim(h)}h: ${r.parts.join(' + ')}',
      );
    case DayType.holwork:
      final extra = h > 8 ? h - 8 : 0.0;
      final r = tierPay(extra, rate, weekdayTiers);
      final suffix = extra > 0 ? ' + ${r.parts.join(' + ')}' : '';
      return (
        amount: wage + r.amount,
        deduction: 0,
        text: 'Holiday work ${_trim(h)}h: 1 day wage ${_money(wage)}$suffix',
      );
    case DayType.sick:
      final deduction = w30 / 8 * h / 2;
      return (
        amount: 0,
        deduction: deduction,
        text: h >= 8
            ? 'Sick leave: half a day’s wage deducted'
            : 'Sick leave ${_trim(h)}h: half of the hourly wage deducted',
      );
    case DayType.personal:
      final deduction = w30 / 8 * h;
      return (
        amount: 0,
        deduction: deduction,
        text: h >= 8
            ? 'Personal leave: a full day’s wage deducted'
            : 'Personal leave ${_trim(h)}h: the hourly wage deducted',
      );
    case DayType.annual:
      return (
        amount: 0,
        deduction: 0,
        text: h < 8 ? 'Annual leave ${_trim(h)}h: paid, no deduction' : '',
      );
    default:
      return (amount: 0, deduction: 0, text: '');
  }
}

class CalculationLine {
  const CalculationLine(this.label, this.text, this.amount, this.deduction);

  final String label;
  final String text;
  final double amount;
  final double deduction;
}

class PeriodCalculation {
  const PeriodCalculation({
    required this.dim,
    required this.rate,
    required this.ot,
    required this.hol,
    required this.ded,
    required this.lines,
    required this.counts,
    required this.annualHours,
    required this.bonus,
    required this.adj,
  });

  final int dim;
  final double rate;
  final double ot;
  final double hol;
  final double ded;
  final List<CalculationLine> lines;
  final Map<DayType, double> counts;
  final double annualHours;
  final double bonus;
  final double adj;

  double get extraPay => ot + hol;
}

PeriodCalculation calculatePeriod(SalaryState s, PayPeriod period) {
  final dim = DateTime(period.year, period.month + 1, 0).day;
  var ot = 0.0;
  var hol = 0.0;
  var ded = 0.0;
  final lines = <CalculationLine>[];
  final counts = <DayType, double>{
    DayType.annual: 0,
    DayType.sick: 0,
    DayType.personal: 0,
  };

  for (final date in period.days) {
    final key = PayPeriod.dayKey(date);
    final entry = s.days[key];
    if (entry == null) continue;
    final dayDim = DateTime(date.year, date.month + 1, 0).day;
    final label = '${date.month}/${date.day} (${_weekdayShort(date.weekday)})';

    final (workPart, leavePart) = entry.parts;
    for (final part in [workPart, leavePart]) {
      if (part == null) continue;
      final result = dayCalc(part, dayDim, s.salary);
      if (part.type == DayType.ot || part.type == DayType.restwork) {
        ot += result.amount;
      }
      if (part.type == DayType.holwork) hol += result.amount;
      ded += result.deduction;
      if (counts.containsKey(part.type)) {
        counts[part.type] = counts[part.type]! + part.hours;
      }
      if (result.text.isNotEmpty) {
        lines.add(
          CalculationLine(label, result.text, result.amount, result.deduction),
        );
      }
    }
  }

  var annualHours = 0.0;
  final prefix = '${period.year}-';
  for (final mapEntry in s.days.entries) {
    if (!mapEntry.key.startsWith(prefix)) continue;
    final leavePart = mapEntry.value.parts.$2;
    if (leavePart?.type == DayType.annual) {
      annualHours += leavePart!.hours;
    }
  }

  final adjustments = s.adj[period.key] ?? const <Adjustment>[];
  final adjTotal = adjustments.fold<double>(
    0,
    (sum, item) => sum + item.amount,
  );

  return PeriodCalculation(
    dim: dim,
    rate: s.salary / dim / 8,
    ot: ot,
    hol: hol,
    ded: ded,
    lines: List.unmodifiable(lines),
    counts: Map.unmodifiable(counts),
    annualHours: annualHours,
    bonus: s.bonus[period.key] ?? 0,
    adj: adjTotal,
  );
}

double netOf(SalaryState s, PeriodCalculation c) =>
    s.salary +
    s.allowance +
    c.ot +
    c.hol +
    c.bonus +
    c.adj -
    c.ded -
    s.insurance -
    s.tax -
    s.otherDed;

bool hasPeriodData(SalaryState s, PayPeriod period) {
  final hasDay = period.days.any(
    (d) => s.days.containsKey(PayPeriod.dayKey(d)),
  );
  return hasDay ||
      (s.bonus[period.key] ?? 0) != 0 ||
      (s.adj[period.key]?.isNotEmpty ?? false);
}

List<({PayPeriod period, PeriodCalculation calc, double net})> lastSixPeriods(
  SalaryState s,
  PayPeriod current,
) {
  return List.generate(6, (i) {
    final period = current.offset(i - 5);
    final calc = calculatePeriod(s, period);
    return (period: period, calc: calc, net: netOf(s, calc));
  });
}

String _weekdayShort(int weekday) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];
