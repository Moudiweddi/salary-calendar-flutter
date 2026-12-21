import 'package:shared_preferences/shared_preferences.dart';

import 'local_copy_storage_stub.dart'
    if (dart.library.js_interop) 'local_copy_storage_web.dart';

export 'local_copy_storage_stub.dart'
    if (dart.library.js_interop) 'local_copy_storage_web.dart';

/// Stores the local salary copy in the same place as the original app:
/// localStorage when "keep signed in" is on, sessionStorage otherwise.
Future<String?> readLocalCopy(String key, SharedPreferences prefs, bool keep) =>
    readLocalCopyImpl(key, prefs, keep);

Future<void> writeLocalCopy(
  String key,
  String value,
  SharedPreferences prefs,
  bool keep,
) => writeLocalCopyImpl(key, value, prefs, keep);

Future<void> removeLocalCopy(String key, SharedPreferences prefs) =>
    removeLocalCopyImpl(key, prefs);
