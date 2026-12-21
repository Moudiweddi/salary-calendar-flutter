import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_storage_stub.dart'
    if (dart.library.js_interop) 'auth_storage_web.dart';

export 'auth_storage_stub.dart'
    if (dart.library.js_interop) 'auth_storage_web.dart';

/// Persists the Supabase session in the original `salary-auth` key.
///
/// With "keep signed in" on, the session is stored in localStorage and survives
/// closing the app. With it off, it is stored in sessionStorage and disappears
/// when the browser tab closes.
class SalaryAuthStorage extends LocalStorage {
  SalaryAuthStorage(this._prefs);

  final SharedPreferences _prefs;

  static const sessionKey = 'salary-auth';

  bool get keep => _prefs.getBool('salaryKeep') ?? false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async =>
      (await readAuth(sessionKey, keep, _prefs)) != null;

  @override
  Future<String?> accessToken() => readAuth(sessionKey, keep, _prefs);

  @override
  Future<void> removePersistedSession() => removeAuth(sessionKey, _prefs);

  @override
  Future<void> persistSession(String persistSessionString) =>
      writeAuth(sessionKey, persistSessionString, keep, _prefs);
}
