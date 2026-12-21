import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;

Future<String?> readLocalCopyImpl(
  String key,
  SharedPreferences prefs,
  bool keep,
) async {
  final storage = keep ? web.window.localStorage : web.window.sessionStorage;
  return storage.getItem(key);
}

Future<void> writeLocalCopyImpl(
  String key,
  String value,
  SharedPreferences prefs,
  bool keep,
) async {
  final storage = keep ? web.window.localStorage : web.window.sessionStorage;
  storage.setItem(key, value);
  if (keep) {
    web.window.sessionStorage.removeItem(key);
  } else {
    web.window.localStorage.removeItem(key);
  }
}

Future<void> removeLocalCopyImpl(String key, SharedPreferences prefs) async {
  web.window.localStorage.removeItem(key);
  web.window.sessionStorage.removeItem(key);
}
