import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/state/preferences.dart';
import '../domain/salary_state.dart';
import 'local_copy_storage.dart';

/// Local envelope, equivalent to `cloud.local` in the web app:
/// `{uid, data, base (cloud version it was based on), dirty, at}`.
class SalarySnapshot {
  const SalarySnapshot({
    required this.data,
    required this.base,
    required this.dirty,
    this.uid = SalaryRepository.localUid,
  });

  final SalaryState data;
  final int base;
  final bool dirty;
  final String uid;

  SalarySnapshot copyWith({
    SalaryState? data,
    int? base,
    bool? dirty,
    String? uid,
  }) => SalarySnapshot(
    data: data ?? this.data,
    base: base ?? this.base,
    dirty: dirty ?? this.dirty,
    uid: uid ?? this.uid,
  );
}

final salaryRepositoryProvider = Provider<SalaryRepository>((ref) {
  return SalaryRepository(ref.watch(sharedPreferencesProvider));
});

class SalaryRepository {
  SalaryRepository(this._prefs);

  static const key = 'salaryLocalV2';
  static const localUid = 'local';

  final SharedPreferences _prefs;

  /// Writes are chained so an older snapshot can never land after a newer one
  /// when several edits happen in quick succession.
  Future<void> _pendingWrite = Future.value();

  bool get keep => _prefs.getBool('salaryKeep') ?? false;

  /// Reads the copy saved on this device for [uid]. Returns null when the
  /// envelope is missing, belongs to another account or cannot be decoded.
  Future<SalarySnapshot?> loadLocal({String? uid}) async {
    final raw = await readLocalCopy(key, _prefs, keep);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final expected = uid ?? localUid;
      if (json['uid'] != expected || json['data'] is! Map) return null;
      return SalarySnapshot(
        uid: expected,
        data: SalaryState.fromJson(
          Map<String, dynamic>.from(json['data'] as Map),
        ),
        base: (json['base'] as num?)?.toInt() ?? 0,
        dirty: json['dirty'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Any older on-device copy kept under the `local` uid. Used once after
  /// sign-in so changes made before logging in are not lost.
  Future<SalarySnapshot?> loadLegacy() => loadLocal(uid: localUid);

  Future<void> saveLocal(
    SalaryState data, {
    String? uid,
    required int base,
    required bool dirty,
  }) async {
    final envelope = <String, dynamic>{
      'uid': uid ?? localUid,
      'data': data.toJson(),
      'base': base,
      'dirty': dirty,
      'at': DateTime.now().millisecondsSinceEpoch,
    };
    final encoded = jsonEncode(envelope);
    final write = _pendingWrite.then(
      (_) => writeLocalCopy(key, encoded, _prefs, keep),
    );
    // A failed write must not block later attempts, but its error is passed
    // back to the caller so the UI can show a sticky failure state.
    _pendingWrite = write.catchError((Object _) {});
    await write;
  }

  Future<void> clearLocal() => removeLocalCopy(key, _prefs);
}
