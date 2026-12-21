import 'package:shared_preferences/shared_preferences.dart';

Future<String?> readLocalCopyImpl(
  String key,
  SharedPreferences prefs,
  bool keep,
) async => prefs.getString(key);

Future<void> writeLocalCopyImpl(
  String key,
  String value,
  SharedPreferences prefs,
  bool keep,
) async => prefs.setString(key, value);

Future<void> removeLocalCopyImpl(String key, SharedPreferences prefs) async =>
    prefs.remove(key);
