import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/auth_controller.dart';
import '../state/salary_controller.dart';

/// Overridable in tests so the 60-second rule can be checked without waiting.
final autoLockClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final autoLockTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 60),
);

/// Mirrors the original visibility handler: a session without "keep me signed
/// in" returns to the login screen after one minute in the background. Kept
/// sessions can reopen offline and are never auto-locked.
class AutoLock extends ConsumerStatefulWidget {
  const AutoLock({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoLock> createState() => _AutoLockState();
}

class _AutoLockState extends ConsumerState<AutoLock>
    with WidgetsBindingObserver {
  DateTime? _hiddenAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _hiddenAt ??= ref.read(autoLockClockProvider)();
      return;
    }
    if (state != AppLifecycleState.resumed) return;

    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt == null) return;

    final auth = ref.read(authControllerProvider).value;
    if (auth == null || auth.keep) return;

    final now = ref.read(autoLockClockProvider)();
    if (now.difference(hiddenAt) >= ref.read(autoLockTimeoutProvider)) {
      ref.read(authControllerProvider.notifier).lock();
    } else {
      unawaited(ref.read(salaryControllerProvider.notifier).pushNow());
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
