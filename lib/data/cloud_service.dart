import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/state/preferences.dart';
import '../domain/salary_state.dart';
import 'auth_storage.dart';
import 'salary_repository.dart';

const supabaseUrl = 'https://pwwcptdwdnxbspnfznqk.supabase.co';
const supabaseKey = 'sb_publishable_mu_xlTvrzZ3yL5xSBuAORg_8ZPwd03o';

const keepKey = 'salaryKeep';
const localKey = 'salaryLocalV2';

final cloudServiceProvider = Provider<CloudService>((ref) {
  return CloudService(ref.watch(sharedPreferencesProvider));
});

/// Set by `main()` when Supabase could not initialize. Null means cloud sync
/// started normally; a value means the app is running in local-only fallback.
final supabaseInitErrorProvider = Provider<String?>((ref) => null);

bool get isSupabaseInitialized {
  try {
    return Supabase.instance.isInitialized;
  } catch (_) {
    return false;
  }
}

class CloudRow {
  const CloudRow({required this.payload, required this.version});

  final SalaryState payload;
  final int version;
}

class SaveResult {
  const SaveResult._({this.version, this.conflict = false, this.error});

  final int? version;
  final bool conflict;
  final Object? error;

  const SaveResult.ok(int version) : this._(version: version);
  const SaveResult.conflict() : this._(conflict: true);
  const SaveResult.error(Object error) : this._(error: error);
}

/// The minimal cached account needed to open the app offline when the phone is
/// set to keep the user signed in.
class CachedUser {
  const CachedUser({required this.id, required this.email, required this.name});

  final String id;
  final String? email;
  final String? name;
}

/// Wrapper around Supabase auth and the `salary_data` table. When Supabase is
/// not initialized (widget tests), the service stays in local-only mode.
class CloudService {
  CloudService(this._prefs);

  final SharedPreferences _prefs;

  bool get isConfigured => isSupabaseInitialized;

  SupabaseClient get _client => Supabase.instance.client;

  Stream<AuthState> get authChanges =>
      isConfigured ? _client.auth.onAuthStateChange : const Stream.empty();

  User? get currentUser => isConfigured ? _client.auth.currentUser : null;

  Session? get currentSession =>
      isConfigured ? _client.auth.currentSession : null;

  bool get keepSignedIn => _prefs.getBool(keepKey) ?? false;

  Future<void> setKeepSignedIn(bool value) => writeKeepFlag(value, _prefs);

  Future<void> purgeLegacyKeys() async {
    const oldKeys = <String>[
      'salaryCalV1',
      'salaryCloudMeta',
      'salaryPinV1',
      'salaryAuthFail',
      'salaryAuthV1',
      'salaryOwner',
    ];
    for (final key in oldKeys) {
      await _prefs.remove(key);
    }
  }

  Future<CachedUser?> cachedUser() async {
    if (!keepSignedIn) return null;
    final raw = await readAuth(SalaryAuthStorage.sessionKey, true, _prefs);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final user = decoded['user'];
      if (user is! Map) return null;
      final id = user['id']?.toString();
      if (id == null || id.isEmpty) return null;
      final metadata = user['user_metadata'];
      return CachedUser(
        id: id,
        email: user['email']?.toString(),
        name: metadata is Map ? metadata['name']?.toString() : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<SalarySnapshot?> loadLocal(String uid) async {
    final current = await loadExact(uid);
    if (current != null) return current;
    // A copy written before signing in is migrated into the new account.
    return loadLegacy();
  }

  Future<SalarySnapshot?> loadExact(String uid) =>
      _repository.loadLocal(uid: uid);

  Future<SalarySnapshot?> loadLegacy() => _repository.loadLegacy();

  Future<void> saveLocal(
    String uid,
    SalaryState data, {
    required int base,
    required bool dirty,
  }) => _repository.saveLocal(data, uid: uid, base: base, dirty: dirty);

  Future<void> clearLocal() => _repository.clearLocal();

  /// Forgets the saved login and the local data copy (login without keep).
  /// Only localStorage is cleared, matching the original `wipeSaved()`, so the
  /// new session in sessionStorage survives.
  Future<void> wipeSaved() async {
    await removeAuthLocalOnly(SalaryAuthStorage.sessionKey, _prefs);
    await clearLocal();
  }

  /// Logout removes login, data copy and the keep choice on every storage.
  Future<void> wipeDevice() async {
    await removeAuth(SalaryAuthStorage.sessionKey, _prefs);
    await clearLocal();
    await removeKeepFlag(_prefs);
  }

  Future<AuthResponse> signUp(
    String email,
    String password,
    String name,
  ) async {
    await setKeepSignedIn(false);
    await wipeSaved();
    return _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
    );
  }

  Future<AuthResponse> signIn(
    String email,
    String password, {
    bool? keep,
  }) async {
    final previous = keepSignedIn;
    final shouldKeep = keep ?? previous;
    await setKeepSignedIn(shouldKeep);
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (!shouldKeep) await wipeSaved();
      return response;
    } catch (e) {
      await setKeepSignedIn(previous);
      rethrow;
    }
  }

  /// Verifies the current password without changing the keep choice or wiping
  /// the local copy (used by "Change password").
  Future<void> verifyPassword(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    try {
      if (isConfigured) await _client.auth.signOut();
    } catch (_) {}
    await wipeDevice();
  }

  Future<void> sendReset(String email) {
    return _client.auth.resetPasswordForEmail(
      email,
      redirectTo: recoveryRedirect(),
    );
  }

  /// The reset link returns to this app with a recovery marker. Supabase also
  /// emits `PASSWORD_RECOVERY` when it detects the tokens in the URL.
  String recoveryRedirect() {
    final base = Uri.base;
    final path = base.hasScheme && base.scheme != 'file'
        ? '${base.origin}${base.path}'
        : base.toString();
    return '$path#type=recovery';
  }

  static bool hasRecoveryMarker() {
    final uri = Uri.base;
    final marker = '$uri'.toLowerCase();
    return marker.contains('type=recovery') ||
        marker.contains('type%3drecovery');
  }

  Future<UserResponse> setPassword(String password) {
    return _client.auth.updateUser(UserAttributes(password: password));
  }

  Future<({CloudRow? row, Object? error})> load(String uid) async {
    try {
      final data = await _client
          .from('salary_data')
          .select('payload,version')
          .eq('user_id', uid)
          .maybeSingle();
      if (data == null) return (row: null, error: null);
      final payload = data['payload'];
      final version = (data['version'] as num?)?.toInt() ?? 0;
      if (payload is! Map) return (row: null, error: null);
      return (
        row: CloudRow(
          payload: SalaryState.fromJson(Map<String, dynamic>.from(payload)),
          version: version,
        ),
        error: null,
      );
    } catch (e) {
      return (row: null, error: e);
    }
  }

  Future<SaveResult> save(String uid, SalaryState payload, int base) async {
    try {
      if (base == 0) {
        await _client.from('salary_data').insert({
          'user_id': uid,
          'payload': payload.toJson(),
          'version': 1,
        });
        return const SaveResult.ok(1);
      }
      final rows = await _client
          .from('salary_data')
          .update({
            'payload': payload.toJson(),
            'version': base + 1,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', uid)
          .eq('version', base)
          .select('version');
      if (rows.isEmpty) return const SaveResult.conflict();
      return SaveResult.ok(base + 1);
    } on PostgrestException catch (e) {
      if (e.code == '23505') return const SaveResult.conflict();
      return SaveResult.error(e);
    } catch (e) {
      return SaveResult.error(e);
    }
  }

  late final SalaryRepository _repository = SalaryRepository(_prefs);
}
