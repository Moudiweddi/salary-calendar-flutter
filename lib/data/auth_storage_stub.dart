import 'package:shared_preferences/shared_preferences.dart';

Future<String?> readAuth(
  String key,
  bool keep,
  SharedPreferences prefs,
) async => prefs.getString(key);

Future<void> writeAuth(
  String key,
  String value,
  bool keep,
  SharedPreferences prefs,
) async => prefs.setString(key, value);

Future<void> removeAuth(String key, SharedPreferences prefs) async =>
    prefs.remove(key);

/// Original `wipeSaved()` only clears localStorage, so a fresh session kept in
/// sessionStorage survives.
Future<void> removeAuthLocalOnly(String key, SharedPreferences prefs) async =>
    prefs.remove(key);

Future<void> writeKeepFlag(bool keep, SharedPreferences prefs) async {
  if (keep) {
    await prefs.setBool('salaryKeep', true);
  } else {
    await prefs.remove('salaryKeep');
  }
}

Future<void> removeKeepFlag(SharedPreferences prefs) async =>
    prefs.remove('salaryKeep');
