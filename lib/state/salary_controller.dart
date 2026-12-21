import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/app_locale.dart';
import '../data/cloud_service.dart';
import '../data/connectivity.dart';
import '../data/salary_repository.dart';
import '../domain/day_entry.dart';
import '../domain/pay_period.dart';
import '../domain/salary_state.dart';
import 'auth_controller.dart';
import 'sync_feedback.dart';

final salaryControllerProvider =
    AsyncNotifierProvider<SalaryController, SalarySnapshot>(
      SalaryController.new,
    );

/// Owns all mutations of the salary payload. Every change is written to the
/// on-device copy first, mirroring `save()` in the original app, then pushed to
/// Supabase about 1.2 seconds after the last edit.
class SalaryController extends AsyncNotifier<SalarySnapshot> {
  CloudService get _cloud => ref.read(cloudServiceProvider);
  String _uid = SalaryRepository.localUid;
  int _base = 0;
  bool _dirty = false;
  bool _ready = false;
  int _changeNo = 0;
  int _loadTries = 0;
  bool _syncing = false;
  Timer? _syncTimer;
  Timer? _retryTimer;
  void Function()? _disposeOnline;
  int _generation = 0;
  bool _disposed = false;

  /// Stale async continuations from an earlier build (for example after an
  /// account switch) must never publish state or write under the old uid.
  bool _isCurrent(int generation) => !_disposed && generation == _generation;

  /// Used by logout to warn about unsaved changes.
  bool get hasUnsaved => _ready && _dirty;

  @override
  Future<SalarySnapshot> build() async {
    ref.watch(cloudServiceProvider);
    final auth = ref.watch(authControllerProvider).value;
    _generation++;
    final generation = _generation;
    _disposed = false;
    _uid = auth?.uid ?? SalaryRepository.localUid;
    _base = 0;
    _dirty = false;
    _ready = false;
    _changeNo = 0;
    _loadTries = 0;
    _syncing = false;
    ref.onDispose(_disposeResources);

    if (_cloud.isConfigured && _uid != SalaryRepository.localUid) {
      _disposeOnline = onOnline(() {
        if (_ready && _dirty) {
          unawaited(pushNow());
        } else {
          unawaited(retryLoad());
        }
      });
    }

    final local = await _cloud.loadExact(_uid);
    final legacy = _uid == SalaryRepository.localUid
        ? null
        : await _cloud.loadLegacy();

    if (auth == null || !_cloud.isConfigured) {
      final snapshot =
          local ??
          SalarySnapshot(
            uid: _uid,
            data: SalaryState.defaults,
            base: 0,
            dirty: false,
          );
      _base = snapshot.base;
      _dirty = snapshot.dirty;
      _ready = true;
      return snapshot;
    }

    return _startSync(local, legacy, auth.offline, generation);
  }

  void _disposeResources() {
    _disposed = true;
    _syncTimer?.cancel();
    _retryTimer?.cancel();
    _syncTimer = null;
    _retryTimer = null;
    _disposeOnline?.call();
    _disposeOnline = null;
  }

  Future<SalarySnapshot> _startSync(
    SalarySnapshot? local,
    SalarySnapshot? legacy,
    bool offline,
    int generation,
  ) async {
    if (offline && local != null) {
      _notice('Offline. Showing the copy saved on this phone.');
      return _adoptLocal(local.copyWith(uid: _uid), generation: generation);
    }

    final result = await _loadWithTimeout(local != null);
    if (result.error != null) {
      if (local != null) {
        _notice('Offline. Showing the copy saved on this phone.');
        _scheduleRetryLoad(generation);
        return _adoptLocal(local.copyWith(uid: _uid), generation: generation);
      }
      _notice('No internet. Connect to load your salary data.');
      _scheduleRetryLoad(generation);
      return _emit(
        SalarySnapshot(
          uid: _uid,
          data: SalaryState.defaults,
          base: 0,
          dirty: false,
        ),
        save: false,
        generation: generation,
      );
    }

    final row = result.row;
    if (local != null && local.dirty) {
      if (row == null || row.version == local.base) {
        final snapshot = local.copyWith(uid: _uid, base: row?.version ?? 0);
        final saved = await _adoptLocal(
          snapshot,
          dirty: true,
          generation: generation,
        );
        unawaited(pushNow());
        return saved;
      }
      // Both this phone and the cloud changed: ask before replacing either.
      final snapshot = local.copyWith(uid: _uid, dirty: true);
      _emit(snapshot, generation: generation);
      _showConflict(
        CloudConflict(
          cloud: row.payload,
          local: snapshot.data,
          cloudVersion: row.version,
          localBase: snapshot.base,
        ),
      );
      return snapshot;
    }

    if (legacy != null && _hasMeaningfulData(legacy.data)) {
      if (row == null) {
        final snapshot = legacy.copyWith(uid: _uid, base: 0, dirty: true);
        final saved = await _adoptLocal(
          snapshot,
          dirty: true,
          generation: generation,
        );
        unawaited(pushNow());
        return saved;
      }
      if (_sameData(legacy.data, row.payload)) {
        return _adopt(row, generation: generation);
      }
      final snapshot = legacy.copyWith(uid: _uid, dirty: true);
      _emit(snapshot, generation: generation);
      _showConflict(
        CloudConflict(
          cloud: row.payload,
          local: snapshot.data,
          cloudVersion: row.version,
          localBase: snapshot.base,
        ),
      );
      return snapshot;
    }

    if (row != null) return _adopt(row, generation: generation);

    return _adoptLocal(
      SalarySnapshot(
        uid: _uid,
        data: SalaryState.defaults,
        base: 0,
        dirty: false,
      ),
      generation: generation,
    );
  }

  Future<({CloudRow? row, Object? error})> _loadWithTimeout(bool hasLocal) =>
      _cloud
          .load(_uid)
          .timeout(
            Duration(seconds: hasLocal ? 8 : 30),
            onTimeout: () => (row: null, error: TimeoutException('Timed out')),
          );

  static bool _hasMeaningfulData(SalaryState data) =>
      data.days.isNotEmpty ||
      data.bonus.isNotEmpty ||
      data.adj.isNotEmpty ||
      data.actual.isNotEmpty;

  static bool _sameData(SalaryState a, SalaryState b) =>
      a.toJson().toString() == b.toJson().toString();

  Future<SalarySnapshot> _adopt(CloudRow row, {required int generation}) async {
    _base = row.version;
    _dirty = false;
    _ready = true;
    _loadTries = 0;
    return _adoptLocal(
      SalarySnapshot(
        uid: _uid,
        data: row.payload,
        base: row.version,
        dirty: false,
      ),
      generation: generation,
    );
  }

  Future<SalarySnapshot> _adoptLocal(
    SalarySnapshot snapshot, {
    bool? dirty,
    required int generation,
  }) async {
    final next = dirty == null ? snapshot : snapshot.copyWith(dirty: dirty);
    _base = next.base;
    _dirty = next.dirty;
    _ready = true;
    await _persist(next, generation);
    return _emit(next, save: false, generation: generation);
  }

  /// The single on-device write path. Failures become a sticky UI flag instead
  /// of being swallowed, and stale generations can neither write nor clear it.
  Future<void> _persist(SalarySnapshot snapshot, int generation) async {
    try {
      await _cloud.saveLocal(
        _uid,
        snapshot.data,
        base: snapshot.base,
        dirty: snapshot.dirty,
      );
      if (_isCurrent(generation)) {
        ref.read(localSaveErrorProvider.notifier).set(false);
      }
    } catch (_) {
      if (_isCurrent(generation)) {
        ref.read(localSaveErrorProvider.notifier).set(true);
      }
    }
  }

  SalarySnapshot _emit(
    SalarySnapshot snapshot, {
    bool save = true,
    required int generation,
  }) {
    if (save) unawaited(_persist(snapshot, generation));
    if (!_isCurrent(generation)) return snapshot;
    state = AsyncValue.data(snapshot);
    return snapshot;
  }

  void _showConflict(CloudConflict conflict) {
    ref.read(conflictProvider.notifier).show(conflict);
  }

  /// Applies a mutation and writes the new payload to the local copy first.
  void _mutate(SalaryState Function(SalaryState current) mutate) {
    final current = state.value;
    if (current == null) return;
    final next = mutate(current.data);
    final nextSnapshot = current.copyWith(uid: _uid, data: next, dirty: true);
    _dirty = true;
    _changeNo++;
    _emit(nextSnapshot, generation: _generation);
    _schedulePush();
  }

  void _schedulePush() {
    if (_uid == SalaryRepository.localUid || !_cloud.isConfigured) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(milliseconds: 1200), () {
      unawaited(pushNow());
    });
  }

  /// Sends the local copy with optimistic concurrency, exactly like
  /// `pushNow()` in the original app.
  Future<void> pushNow() async {
    if (_uid == SalaryRepository.localUid || !_ready || _syncing || !_dirty) {
      return;
    }
    final generation = _generation;
    if (!isOnline) {
      _notice(
        _cloud.keepSignedIn
            ? 'No internet. Your change is kept on this phone and will upload when you are back online.'
            : 'No internet. Change not saved yet.',
      );
      return;
    }

    _syncTimer?.cancel();
    _syncing = true;
    final sent = _changeNo;
    final base = _base;
    SaveResult result;
    try {
      result = await _cloud.save(
        _uid,
        state.value?.data ?? SalaryState.defaults,
        base,
      );
    } catch (e) {
      result = SaveResult.error(e);
    }
    _syncing = false;
    if (!_isCurrent(generation)) return;

    if (result.conflict) {
      unawaited(_resolveConflictFromCloud(generation));
      return;
    }
    if (result.error != null) {
      _notice('Not saved. Check your internet connection.');
      _retryTimer?.cancel();
      _retryTimer = Timer(const Duration(seconds: 15), () {
        unawaited(pushNow());
      });
      return;
    }

    _base = result.version ?? base;
    _dirty = _changeNo != sent;
    final latest = state.value?.data ?? SalaryState.defaults;
    await _persist(
      SalarySnapshot(uid: _uid, data: latest, base: _base, dirty: _dirty),
      generation,
    );
    if (!_isCurrent(generation)) return;
    if (state.value != null) {
      state = AsyncValue.data(
        state.value!.copyWith(base: _base, dirty: _dirty),
      );
    }
    _notice('Saved online');
    if (_dirty) unawaited(pushNow());
  }

  Future<void> _resolveConflictFromCloud(int generation) async {
    final loaded = await _cloud.load(_uid);
    if (!_isCurrent(generation)) return;
    if (loaded.error != null || loaded.row == null || state.value == null) {
      _notice('No internet. Changes are kept until you are back online.');
      return;
    }
    final current = state.value;
    if (current == null) return;
    _showConflict(
      CloudConflict(
        cloud: loaded.row!.payload,
        local: current.data,
        cloudVersion: loaded.row!.version,
        localBase: _base,
      ),
    );
  }

  /// The conflict dialog's "keep this phone" action.
  Future<void> keepThisPhone(CloudConflict conflict) async {
    final generation = _generation;
    ref.read(conflictProvider.notifier).clear();
    _base = conflict.cloudVersion;
    _dirty = true;
    final snapshot = SalarySnapshot(
      uid: _uid,
      data: conflict.local,
      base: _base,
      dirty: true,
    );
    await _adoptLocal(snapshot, dirty: true, generation: generation);
    unawaited(pushNow());
  }

  /// The conflict dialog's "use cloud copy" action.
  Future<void> useCloudCopy(CloudConflict conflict) async {
    final generation = _generation;
    ref.read(conflictProvider.notifier).clear();
    await _adopt(
      CloudRow(payload: conflict.cloud, version: conflict.cloudVersion),
      generation: generation,
    );
  }

  /// Retries the initial cloud load quietly after being offline.
  Future<void> retryLoad() async {
    if (_uid == SalaryRepository.localUid || !_ready || _syncing) return;
    final generation = _generation;
    final result = await _cloud.load(_uid);
    if (!_isCurrent(generation)) return;
    if (result.error != null) {
      _loadTries++;
      if (_loadTries <= 5) _scheduleRetryLoad(generation);
      return;
    }
    _loadTries = 0;
    if (_dirty) {
      unawaited(pushNow());
      return;
    }
    final row = result.row;
    if (row == null || row.version == _base) return;
    await _adopt(row, generation: generation);
  }

  void _scheduleRetryLoad(int generation) {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 15), () {
      if (_isCurrent(generation)) unawaited(retryLoad());
    });
  }

  void _notice(String key, [Map<String, String>? vars]) {
    ref
        .read(noticeProvider.notifier)
        .show(ref.read(stringsProvider).t(key, vars));
  }

  void addDay({
    required DateTime date,
    required DayType type,
    required double hours,
  }) {
    final key = PayPeriod.dayKey(date);
    _mutate((s) {
      final existing = s.days[key];
      final merged = DayEntry.merge(existing, type, hours);
      return s.copyWith(days: {...s.days, key: merged});
    });
  }

  void clearDay(String key) => setDay(key, null);

  void setDay(String key, DayEntry? entry) {
    _mutate((s) {
      final days = {...s.days};
      if (entry == null) {
        days.remove(key);
      } else {
        days[key] = entry;
      }
      return s.copyWith(days: days);
    });
  }

  void setBonus(PayPeriod period, double value) {
    _mutate((s) => s.copyWith(bonus: {...s.bonus, period.key: value}));
  }

  void setActual(PayPeriod period, double? value) {
    _mutate((s) {
      final actual = {...s.actual};
      if (value == null) {
        actual.remove(period.key);
      } else {
        actual[period.key] = value;
      }
      return s.copyWith(actual: actual);
    });
  }

  void addAdjustment(PayPeriod period, String label, double amount) {
    final name = label.trim();
    if (name.isEmpty) return;
    _mutate((s) {
      final adj = {...s.adj};
      adj[period.key] = [
        ...(adj[period.key] ?? const <Adjustment>[]),
        Adjustment(name, amount),
      ];
      return s.copyWith(adj: adj);
    });
  }

  void removeAdjustment(PayPeriod period, int index) {
    _mutate((s) {
      final current = s.adj[period.key] ?? const <Adjustment>[];
      if (index < 0 || index >= current.length) return s;
      final adj = {...s.adj};
      final next = [...current]..removeAt(index);
      if (next.isEmpty) {
        adj.remove(period.key);
      } else {
        adj[period.key] = next;
      }
      return s.copyWith(adj: adj);
    });
  }

  void setSalary(double value) => _mutate((s) => s.copyWith(salary: value));
  void setInsurance(double value) =>
      _mutate((s) => s.copyWith(insurance: value));
  void setQuota(double value) => _mutate((s) => s.copyWith(quota: value));
  void setAllowance(double value) =>
      _mutate((s) => s.copyWith(allowance: value));
  void setTax(double value) => _mutate((s) => s.copyWith(tax: value));
  void setOtherDed(double value) => _mutate((s) => s.copyWith(otherDed: value));

  void replaceData(SalaryState data) => _mutate((_) => data);

  void resetData() => _mutate((_) => SalaryState.defaults);
}
