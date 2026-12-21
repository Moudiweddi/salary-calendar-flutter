import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n/app_locale.dart';
import '../state/salary_controller.dart';
import '../state/sync_feedback.dart';

/// Shows sync snackbars and the "another phone saved first" dialog anywhere in
/// the app.
class SyncFeedback extends ConsumerStatefulWidget {
  const SyncFeedback({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SyncFeedback> createState() => _SyncFeedbackState();
}

class _SyncFeedbackState extends ConsumerState<SyncFeedback> {
  int? _lastNoticeId;
  Object? _lastConflict;

  void _onNotice(SyncNotice? previous, SyncNotice? next) {
    if (next == null || next.id == _lastNoticeId) return;
    _lastNoticeId = next.id;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(next.message),
          duration: const Duration(milliseconds: 1800),
        ),
      );
    });
  }

  void _onConflict(CloudConflict? previous, CloudConflict? next) {
    if (next == null || identical(next, _lastConflict)) return;
    _lastConflict = next;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _showConflict(next);
    });
  }

  Future<void> _showConflict(CloudConflict conflict) async {
    final strings = ref.read(stringsProvider);
    if (!mounted) return;
    final choice = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return PopScope<bool>(
          // Android back must never silently choose "use cloud copy".
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) Navigator.of(context).pop();
          },
          child: AlertDialog(
            icon: Icon(Icons.sync_problem_rounded, color: scheme.primary),
            title: Text(
              strings.t('Your salary data was also changed on another phone.'),
            ),
            content: Text(
              strings.t(
                "OK = keep THIS phone's data and replace the cloud copy.\n\nCancel = use the cloud copy and discard this phone's unsaved changes.",
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(strings.t('Use cloud copy')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(strings.t('Keep this phone')),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    final current = ref.read(conflictProvider);
    if (current == null) return;
    ref.read(conflictProvider.notifier).clear();
    final controller = ref.read(salaryControllerProvider.notifier);
    if (choice == true) {
      await controller.keepThisPhone(current);
    } else if (choice == false) {
      await controller.useCloudCopy(current);
    } else {
      // Dismissed by the system back gesture: keep local edits untouched.
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            strings.t(
              'Conflict not resolved. Your local changes are safe on this phone.',
            ),
          ),
        ),
      );
    }
    _lastConflict = null;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(noticeProvider, (previous, next) => _onNotice(previous, next));
    ref.listen(
      conflictProvider,
      (previous, next) => _onConflict(previous, next),
    );
    return widget.child;
  }
}
