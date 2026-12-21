// ignore_for_file: avoid_print
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

Future<void> main() async {
  final date = DateTime(2026, 1, 26);
  for (final locale in ['ar', 'ar-u-nu-latn', 'ar_u_nu_latn']) {
    await initializeDateFormatting(locale);
    try {
      print('$locale => ${DateFormat('MMM d', locale).format(date)}');
    } catch (e) {
      print('$locale => ERROR $e');
    }
  }
}
