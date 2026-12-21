import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/salary_state.dart';

/// A one-off snackbar message. The id makes repeated identical messages show
/// again instead of being collapsed by Riverpod's value equality.
class SyncNotice {
  const SyncNotice(this.id, this.message);

  final int id;
  final String message;
}

final noticeProvider = NotifierProvider<NoticeController, SyncNotice?>(
  NoticeController.new,
);

class NoticeController extends Notifier<SyncNotice?> {
  int _id = 0;

  @override
  SyncNotice? build() => null;

  void show(String message) => state = SyncNotice(++_id, message);

  void clear() => state = null;
}

/// Cloud wrote a newer version than this phone's base. The user chooses which
/// copy wins; nothing is overwritten silently.
class CloudConflict {
  const CloudConflict({
    required this.cloud,
    required this.local,
    required this.cloudVersion,
    required this.localBase,
  });

  final SalaryState cloud;
  final SalaryState local;
  final int cloudVersion;
  final int localBase;
}

final conflictProvider = NotifierProvider<ConflictController, CloudConflict?>(
  ConflictController.new,
);

class ConflictController extends Notifier<CloudConflict?> {
  @override
  CloudConflict? build() => null;

  void show(CloudConflict conflict) => state = conflict;

  void clear() => state = null;
}

/// Sticky failure state for the on-device write. Unlike a snackbar this stays
/// visible until a later write actually succeeds, so a failed save can never
/// look like "saved".
final localSaveErrorProvider = NotifierProvider<LocalSaveErrorController, bool>(
  LocalSaveErrorController.new,
);

class LocalSaveErrorController extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool failed) => state = failed;
}
