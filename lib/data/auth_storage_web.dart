import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;

Future<String?> readAuth(String key, bool keep, SharedPreferences prefs) async {
  final storage = keep ? web.window.localStorage : web.window.sessionStorage;
  return storage.getItem(key);
}

Future<void> writeAuth(
  String key,
  String value,
  bool keep,
  SharedPreferences prefs,
) async {
  final storage = keep ? web.window.localStorage : web.window.sessionStorage;
  storage.setItem(key, value);
  if (keep) {
    web.window.sessionStorage.removeItem(key);
  } else {
    web.window.localStorage.removeItem(key);
  }
}

Future<void> removeAuth(String key, SharedPreferences prefs) async {
  web.window.localStorage.removeItem(key);
  web.window.sessionStorage.removeItem(key);
}

Future<void> removeAuthLocalOnly(String key, SharedPreferences prefs) async =>
    web.window.localStorage.removeItem(key);

Future<void> writeKeepFlag(bool keep, SharedPreferences prefs) async {
  if (keep) {
    await prefs.setBool('salaryKeep', true);
    web.window.localStorage.setItem('salaryKeep', '1');
    web.window.sessionStorage.removeItem('salaryKeep');
  } else {
    await prefs.remove('salaryKeep');
    web.window.localStorage.removeItem('salaryKeep');
    web.window.sessionStorage.removeItem('salaryKeep');
  }
}

Future<void> removeKeepFlag(SharedPreferences prefs) async {
  await prefs.remove('salaryKeep');
  web.window.localStorage.removeItem('salaryKeep');
  web.window.sessionStorage.removeItem('salaryKeep');
}
