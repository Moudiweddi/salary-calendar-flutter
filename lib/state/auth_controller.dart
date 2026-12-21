import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/cloud_service.dart';

/// Signed-in account shown by the auth gate and the Settings account card.
class AuthInfo {
  const AuthInfo({
    required this.uid,
    required this.email,
    required this.name,
    required this.keep,
    this.offline = false,
  });

  final String uid;
  final String? email;
  final String? name;
  final bool keep;
  final bool offline;

  String get displayName {
    final value = name?.trim();
    if (value != null && value.isNotEmpty) return value;
    return email ?? uid;
  }

  static AuthInfo from(User user, {required bool keep, bool offline = false}) {
    return AuthInfo(
      uid: user.id,
      email: user.email,
      name: user.userMetadata?['name']?.toString(),
      keep: keep,
      offline: offline,
    );
  }
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

enum SignUpOutcome { signedIn, confirmEmail }

final recoveryProvider = NotifierProvider<RecoveryController, bool>(
  RecoveryController.new,
);

class RecoveryController extends Notifier<bool> {
  @override
  bool build() => CloudService.hasRecoveryMarker();

  void set(bool value) => state = value;
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthInfo?>(
  AuthController.new,
);

/// Owns session restore, login/signup/reset actions and the auth stream.
class AuthController extends AsyncNotifier<AuthInfo?> {
  CloudService get _cloud => ref.read(cloudServiceProvider);
  bool _listening = false;
  bool _building = false;
  bool _disposed = false;
  AuthState? _pendingAuthChange;

  @override
  Future<AuthInfo?> build() async {
    ref.watch(cloudServiceProvider);
    if (!_cloud.isConfigured) return null;

    // The auth stream replays its current event on subscribe. Events that
    // arrive while the initial value resolves are queued, never dropped.
    _building = true;
    _disposed = false;
    if (!_listening) {
      _listening = true;
      final subscription = _cloud.authChanges.listen(_onAuthChange);
      ref.onDispose(() {
        _listening = false;
        _disposed = true;
        subscription.cancel();
      });
    }

    AuthInfo? initial;
    final session = _cloud.currentSession;
    if (session != null) {
      initial = AuthInfo.from(
        session.user,
        keep: _cloud.keepSignedIn,
        offline: false,
      );
    } else {
      final cached = await _cloud.cachedUser();
      if (cached != null) {
        initial = AuthInfo(
          uid: cached.id,
          email: cached.email,
          name: cached.name,
          keep: true,
          offline: true,
        );
      }
    }

    _building = false;
    final pending = _pendingAuthChange;
    _pendingAuthChange = null;
    if (pending != null) {
      Future.microtask(() {
        if (!_disposed) _applyAuthChange(pending);
      });
    }
    return initial;
  }

  void _onAuthChange(AuthState change) {
    if (change.event == AuthChangeEvent.passwordRecovery) {
      ref.read(recoveryProvider.notifier).set(true);
    }
    if (_building) {
      _pendingAuthChange = change;
      return;
    }
    _applyAuthChange(change);
  }

  void _applyAuthChange(AuthState change) {
    if (_disposed) return;
    if (change.event == AuthChangeEvent.signedOut) {
      state = const AsyncValue.data(null);
      return;
    }
    final user = change.session?.user ?? _cloud.currentUser;
    if (user == null) return;
    state = AsyncValue.data(AuthInfo.from(user, keep: _cloud.keepSignedIn));
  }

  /// Kept for callers that sign in before `build()` has subscribed.
  void ensureListening() {
    if (_listening || !_cloud.isConfigured) return;
    _listening = true;
    final subscription = _cloud.authChanges.listen(_onAuthChange);
    ref.onDispose(() {
      _listening = false;
      _disposed = true;
      subscription.cancel();
    });
  }

  Future<String?> signIn({
    required String email,
    required String password,
    required bool keep,
  }) async {
    try {
      final response = await _cloud.signIn(email.trim(), password, keep: keep);
      final user = response.session?.user ?? response.user;
      if (user != null) {
        state = AsyncValue.data(AuthInfo.from(user, keep: keep));
      } else {
        state = const AsyncValue.data(null);
      }
      ensureListening();
      return null;
    } catch (e) {
      return friendlyMessage(e);
    }
  }

  Future<SignUpOutcome> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _cloud.signUp(email.trim(), password, name.trim());
      final user = response.session?.user ?? response.user;
      if (response.session == null) {
        return SignUpOutcome.confirmEmail;
      }
      if (user != null) {
        state = AsyncValue.data(AuthInfo.from(user, keep: _cloud.keepSignedIn));
      }
      ensureListening();
      return SignUpOutcome.signedIn;
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(friendlyMessage(e) ?? e.toString());
    }
  }

  Future<void> sendReset(String email) async {
    try {
      await _cloud.sendReset(email.trim());
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(friendlyMessage(e) ?? e.toString());
    }
  }

  Future<void> setNewPassword(String password) async {
    try {
      await _cloud.setPassword(password);
      ref.read(recoveryProvider.notifier).set(false);
      final user = _cloud.currentUser;
      if (user != null) {
        state = AsyncValue.data(AuthInfo.from(user, keep: _cloud.keepSignedIn));
      }
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(friendlyMessage(e) ?? e.toString());
    }
  }

  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    final info = state.value;
    if (info == null) throw const AuthFailure('Please log in again.');
    final email = info.email ?? _cloud.currentUser?.email;
    if (email == null || email.isEmpty) {
      throw const AuthFailure('Please log in again.');
    }
    try {
      await _cloud.verifyPassword(email, current);
    } catch (_) {
      throw const AuthFailure('Current password is wrong.');
    }
    try {
      await _cloud.setPassword(next);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(friendlyMessage(e) ?? e.toString());
    }
  }

  Future<void> signOut() async {
    await _cloud.signOut();
    ref.read(recoveryProvider.notifier).set(false);
    state = const AsyncValue.data(null);
  }

  /// Original `lockApp()`: hides the app and goes back to login without
  /// signing out of the cloud account or deleting the saved session.
  void lock() {
    ref.read(recoveryProvider.notifier).set(false);
    state = const AsyncValue.data(null);
  }

  /// Converts Supabase messages into the short messages used by the original
  /// app. Returns null for server messages that should be shown as-is.
  static String? friendlyMessage(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('invalid login credentials') ||
        text.contains('invalid password')) {
      return 'Wrong email or password.';
    }
    if (text.contains('email not confirmed')) {
      return 'Please confirm your email first. Check your inbox.';
    }
    if (text.contains('too many requests') || text.contains('rate limit')) {
      return 'Too many attempts. Wait a few minutes and try again.';
    }
    if (text.contains('socketexception') ||
        text.contains('network') ||
        text.contains('failed to host') ||
        text.contains('clientexception') ||
        text.contains('fetch')) {
      return 'No internet connection. Try again when you are online.';
    }
    if (error is AuthFailure) return error.message;
    return null;
  }
}
