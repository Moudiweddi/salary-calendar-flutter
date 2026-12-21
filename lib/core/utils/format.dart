import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../domain/pay_period.dart';

final _number = NumberFormat.decimalPattern('en_US');

String fmtNumber(num value) => _number.format(value.round());
String fmtMoney(num value) => 'NT\$ ${fmtNumber(value)}';

String fmtSignedMoney(num value) {
  final sign = value < 0 ? '−' : '+';
  return '$sign${fmtNumber(value.abs())}';
}

String formatPeriod(PayPeriod period, Locale locale) {
  final localeName = locale.languageCode == 'zh'
      ? 'zh_TW'
      : locale.languageCode == 'ar'
      ? 'ar'
      : locale.languageCode == 'fr'
      ? 'fr_FR'
      : 'en_US';
  final start = DateFormat('MMM d', localeName).format(period.start);
  final end = DateFormat('MMM d', localeName).format(period.end);
  return '$start – $end, ${period.end.year}';
}

/// Mirrors the original `fmtLeave`: 8 hours = 1 day.
String fmtLeave(double hours) {
  final days = (hours / 8 + 1e-9).floor();
  final remainder = ((hours - days * 8) * 100).round() / 100;
  final parts = <String>[];
  if (days > 0) parts.add('${days}d');
  if (remainder > 0) parts.add('${_trim(remainder)}h');
  return parts.isEmpty ? '0d' : parts.join(' ');
}

String _trim(double v) {
  var s = v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  return s;
}
