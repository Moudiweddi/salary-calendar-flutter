import 'dart:typed_data';

import '../../core/i18n/app_locale.dart';
import '../../domain/salary_state.dart';
import 'export_service_types.dart';

class ExportService {
  static Future<ExportResult> exportSalaryExcel({
    required SalaryState data,
    required Strings strings,
  }) async {
    return ExportResult.failed;
  }

  static Future<ExportResult> downloadBytes({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    return ExportResult.failed;
  }

  static Future<String?> pickBackupText() async => null;
}
