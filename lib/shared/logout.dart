import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n/app_locale.dart';
import '../data/cloud_service.dart';
import '../state/auth_controller.dart';
import '../state/salary_controller.dart';

/// Logs out after trying to upload pending changes, exactly like the original
/// `logout()`: never discard unsaved work without asking.
Future<void> logout(BuildContext context, WidgetRef ref) async {
  final strings = ref.read(stringsProvider);
  final cloud = ref.read(cloudServiceProvider);
  if (!cloud.isConfigured) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(strings.t('Cloud sync is not available in this build.')),
      ),
    );
    return;
  }

  // Never wipe the device copy while the salary state is unknown: `hasUnsaved`
  // is false during loading and after an error, which is not the same as "safe".
  final salaryState = ref.read(salaryControllerProvider);
  if (salaryState.isLoading || salaryState.hasError) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          strings.t(
            'Your salary data is still loading or could not be read. Try again in a moment.',
          ),
        ),
      ),
    );
    return;
  }

  final salary = ref.read(salaryControllerProvider.notifier);
  if (salary.hasUnsaved) {
    await salary.pushNow();
    if (salary.hasUnsaved && context.mounted) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.t('Log out')),
          content: Text(
            strings.t(
              'Some changes are not saved online yet. Log out anyway? They will be lost.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(strings.t('Log out')),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
  }
  await ref.read(authControllerProvider.notifier).signOut();
}
