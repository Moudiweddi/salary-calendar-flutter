import 'dart:js_interop';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:web/web.dart' as web;

import '../../core/i18n/app_locale.dart';
import '../../domain/day_entry.dart';
import '../../domain/pay_period.dart';
import '../../domain/payroll.dart';
import '../../domain/salary_state.dart';
import 'export_service_types.dart';

/// Builds the original Excel export (one sheet per period + a Summary sheet)
/// and triggers a browser download.
class ExportService {
  static Future<ExportResult> exportSalaryExcel({
    required SalaryState data,
    required Strings strings,
  }) async {
    final bytes = _buildWorkbook(data: data, strings: strings);
    final name =
        'salary-calendar-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.xlsx';
    return downloadBytes(
      name: name,
      bytes: bytes,
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  static Uint8List _buildWorkbook({
    required SalaryState data,
    required Strings strings,
  }) {
    final excel = Excel.createExcel();
    final summaryName = strings.t('Summary');
    excel.rename('Sheet1', summaryName);
    final summary = excel[sheetName(summaryName)];
    _fillSheet(summary, [
      [
        'Pay period (26th to 25th)',
        'Base (incl. meal)',
        'Overtime',
        'Holiday work',
        'Performance bonus',
        'Leave deduction',
        'Insurance',
        'Estimated take-home',
        'Annual leave used (h)',
        'Sick leave (h)',
        'Personal leave (h)',
      ].map((e) => TextCellValue(strings.t(e))).toList(),
    ]);

    final months = <String>{};
    for (final key in data.days.keys) {
      months.add(PayPeriod.fromDateKey(key).key);
    }
    months.addAll(data.bonus.keys);
    months.addAll(data.adj.keys);
    months.addAll(data.actual.keys);

    final sorted = months.toList()..sort();
    for (final ym in sorted) {
      final parts = ym.split('-');
      final period = PayPeriod(int.parse(parts[0]), int.parse(parts[1]));
      final calc = calculatePeriod(data, period);
      final net = netOf(data, calc);

      summary.appendRow([
        TextCellValue(period.key),
        _num(data.salary),
        _num(calc.ot),
        _num(calc.hol),
        _num(calc.bonus),
        _num(calc.ded),
        _num(data.insurance),
        _num(net),
        _num(calc.annualHours),
        _num(calc.counts[DayType.sick] ?? 0),
        _num(calc.counts[DayType.personal] ?? 0),
      ]);

      final rows = <List<CellValue>>[
        [
          'Date',
          'Weekday',
          'Type',
          'Hours',
          'Hourly rate',
          'Amount added',
          'Amount deducted',
          'Calculation',
        ].map((e) => TextCellValue(strings.t(e))).toList(),
      ];

      for (final date in period.days) {
        final key = PayPeriod.dayKey(date);
        final entry = data.days[key];
        if (entry == null) continue;
        final dayDim = DateTime(date.year, date.month + 1, 0).day;
        final weekday = DateFormat(
          'EEE',
          strings.language.labelLocale,
        ).format(date);
        final (workPart, leavePart) = entry.parts;
        for (final part in [workPart, leavePart]) {
          if (part == null) continue;
          final result = dayCalc(part, dayDim, data.salary);
          rows.add([
            TextCellValue(key),
            TextCellValue(weekday),
            TextCellValue(strings.t(part.type.label)),
            _num(part.hours),
            _num(data.salary / dayDim / 8),
            _num(result.amount),
            _num(result.deduction),
            TextCellValue(result.text),
          ]);
        }
      }

      rows.add(<CellValue>[]);
      rows.add([TextCellValue(strings.t('Month totals'))]);
      rows.add([
        TextCellValue(strings.t('Base (incl. meal)')),
        _num(data.salary),
      ]);
      rows.add([TextCellValue(strings.t('Overtime')), _num(calc.ot)]);
      rows.add([TextCellValue(strings.t('Holiday work')), _num(calc.hol)]);
      rows.add([
        TextCellValue(strings.t('Performance bonus')),
        _num(calc.bonus),
      ]);
      rows.add([TextCellValue(strings.t('Leave deduction')), _num(calc.ded)]);
      rows.add([TextCellValue(strings.t('Insurance')), _num(data.insurance)]);
      rows.add([TextCellValue(strings.t('Estimated take-home')), _num(net)]);

      final sheet = excel[sheetName('${strings.t('Pay')} ${period.key}')];
      _fillSheet(sheet, rows);
    }

    excel.setDefaultSheet(summaryName);
    final encoded = excel.encode();
    if (encoded == null) {
      return Uint8List(0);
    }
    return Uint8List.fromList(encoded);
  }

  static void _fillSheet(Sheet sheet, List<List<CellValue>> rows) {
    for (var r = 0; r < rows.length; r++) {
      for (var c = 0; c < rows[r].length; c++) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r))
                .value =
            rows[r][c];
      }
    }
  }

  static CellValue _num(double value) {
    final rounded = (value * 100).roundToDouble() / 100;
    if (rounded == rounded.roundToDouble()) {
      return IntCellValue(rounded.toInt());
    }
    return DoubleCellValue(rounded);
  }

  static String sheetName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[:\\/?*\[\]]'), ' ').trim();
    if (cleaned.isEmpty) return 'Sheet';
    return cleaned.length <= 31 ? cleaned : cleaned.substring(0, 31);
  }

  static Future<ExportResult> downloadBytes({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    try {
      final blob = web.Blob(
        <JSAny>[bytes.toJS].toJS,
        web.BlobPropertyBag(type: mimeType),
      );
      final url = web.URL.createObjectURL(blob);
      final anchor = web.HTMLAnchorElement()
        ..href = url
        ..download = name
        ..style.display = 'none';
      web.document.body?.append(anchor);
      anchor.click();
      anchor.remove();
      web.URL.revokeObjectURL(url);
      return ExportResult.saved;
    } catch (_) {
      return ExportResult.failed;
    }
  }

  static Future<String?> pickBackupText() async {
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = '.json,application/json';
    web.document.body?.append(input);
    try {
      input.click();
      await input.onChange.first.timeout(
        const Duration(minutes: 5),
        onTimeout: () => web.Event('timeout'),
      );
      final files = input.files;
      if (files == null || files.length == 0) return null;
      final file = files.item(0);
      if (file == null) return null;
      final reader = web.FileReader();
      reader.readAsText(file);
      await reader.onLoadEnd.first;
      return (reader.result as JSString).toDart;
    } finally {
      input.remove();
    }
  }
}
