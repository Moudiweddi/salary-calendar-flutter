import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/i18n/app_locale.dart';
import '../../core/state/accent_controller.dart';
import '../../core/state/theme_controller.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/cloud_service.dart';
import '../../domain/salary_state.dart';
import '../../shared/language_selector.dart';
import '../../shared/logout.dart';
import '../../shared/password_strength.dart';
import '../../state/auth_controller.dart';
import '../../state/overview_providers.dart';
import '../../state/salary_controller.dart';
import 'export_service_stub.dart'
    if (dart.library.js_interop) 'export_service_web.dart';

/// Settings screen: language, salary values, appearance, backup/restore and
/// Excel export. Values persist through the same keys/shape as the original.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _salary;
  late final TextEditingController _insurance;
  late final TextEditingController _quota;
  late final TextEditingController _allowance;
  late final TextEditingController _tax;
  late final TextEditingController _otherDed;
  bool _synced = false;
  String? _backupMessage;
  bool _backupOk = false;
  String? _exportMessage;
  bool _exportOk = false;

  @override
  void initState() {
    super.initState();
    _salary = TextEditingController();
    _insurance = TextEditingController();
    _quota = TextEditingController();
    _allowance = TextEditingController();
    _tax = TextEditingController();
    _otherDed = TextEditingController();
  }

  @override
  void dispose() {
    _salary.dispose();
    _insurance.dispose();
    _quota.dispose();
    _allowance.dispose();
    _tax.dispose();
    _otherDed.dispose();
    super.dispose();
  }

  void _syncFrom(SalaryState data) {
    void set(TextEditingController c, double value) {
      final text = _trim(value);
      if (c.text != text) c.text = text;
    }

    set(_salary, data.salary);
    set(_insurance, data.insurance);
    set(_quota, data.quota);
    set(_allowance, data.allowance);
    set(_tax, data.tax);
    set(_otherDed, data.otherDed);
    _synced = true;
  }

  static String _trim(double value) {
    var s = value.toString();
    if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
    return s;
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1800),
      ),
    );
  }

  /// Backup and export keep their result inline, like the original pages.
  void _backupStatus(String message, {bool ok = false}) {
    if (!mounted) return;
    setState(() {
      _backupMessage = message;
      _backupOk = ok;
    });
  }

  void _exportStatus(String message, {bool ok = false}) {
    if (!mounted) return;
    setState(() {
      _exportMessage = message;
      _exportOk = ok;
    });
  }

  void _saveNumber(
    TextEditingController controller,
    void Function(double) set, {
    bool allowNegative = false,
  }) {
    final value = double.tryParse(controller.text.trim());
    if (value == null) return;
    if (!allowNegative && value < 0) return;
    set(value);
    _toast(ref.read(stringsProvider).t('Settings saved'));
  }

  Future<void> _export() async {
    final data = ref.read(salaryControllerProvider).value?.data;
    if (data == null) return;
    final strings = ref.read(stringsProvider);
    final result = await ExportService.exportSalaryExcel(
      data: data,
      strings: strings,
    );
    _exportStatus(strings.t(result.messageKey), ok: result.isSuccess);
  }

  Future<void> _downloadBackup() async {
    final data = ref.read(salaryControllerProvider).value?.data;
    if (data == null) return;
    final payload = {
      'app': 'salary-calendar',
      'v': appDisplayVersion,
      'data': data.toJson(),
    };
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(payload)));
    final name =
        'salary-backup-${DateTime.now().toIso8601String().substring(0, 10)}.json';
    final result = await ExportService.downloadBytes(
      name: name,
      bytes: bytes,
      mimeType: 'application/json',
    );
    _backupStatus(
      ref.read(stringsProvider).t(result.messageKey),
      ok: result.isSuccess,
    );
  }

  Future<void> _restoreBackup() async {
    final strings = ref.read(stringsProvider);
    try {
      final text = await ExportService.pickBackupText();
      if (text == null) return;
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) {
        _backupStatus(strings.t('This file is not a valid backup.'));
        return;
      }
      final payload = decoded['data'] is Map<String, dynamic>
          ? decoded['data'] as Map<String, dynamic>
          : decoded;
      final hasShape = payload['days'] is Map || payload['salary'] != null;
      final isAppBackup = decoded['app'] == 'salary-calendar';
      if (!hasShape && !isAppBackup) {
        _backupStatus(strings.t('This file is not a valid backup.'));
        return;
      }
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.t('Restore from backup')),
          content: Text(
            strings.t('Replace all current data with this backup?'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t('Close')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(strings.t('Restore from backup')),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final data = SalaryState.fromJson(payload);
      ref.read(salaryControllerProvider.notifier).replaceData(data);
      _syncFrom(data);
      _backupStatus(strings.t('Backup restored.'), ok: true);
    } catch (_) {
      _backupStatus(strings.t('This file is not a valid backup.'));
    }
  }

  Future<void> _changePassword() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _ChangePasswordDialog(
        onSaved: () => _toast(ref.read(stringsProvider).t('Password changed.')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(salaryDataProvider);
    if (!_synced) _syncFrom(data);

    final strings = ref.watch(stringsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final accent = ref.watch(accentProvider);
    final auth = ref.watch(authControllerProvider).value;
    final cloud = ref.watch(cloudServiceProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final salaryCard = AppSectionCard(
      title: strings.t('Settings'),
      icon: Icons.tune_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LanguageSelector(),
          const SizedBox(height: 16),
          _GroupLabel(label: strings.t('Monthly salary incl. meal (NT\$)')),
          const SizedBox(height: 10),
          _NumberField(
            controller: _salary,
            label: strings.t('Monthly salary incl. meal (NT\$)'),
            icon: Icons.payments_outlined,
            onDone: () => _saveNumber(
              _salary,
              ref.read(salaryControllerProvider.notifier).setSalary,
            ),
          ),
          const SizedBox(height: 12),
          _NumberField(
            controller: _insurance,
            label: strings.t('Insurance per month (NT\$)'),
            icon: Icons.shield_outlined,
            onDone: () => _saveNumber(
              _insurance,
              ref.read(salaryControllerProvider.notifier).setInsurance,
            ),
          ),
          const SizedBox(height: 12),
          _NumberField(
            controller: _quota,
            label: strings.t('Annual leave per year (days)'),
            icon: Icons.beach_access_outlined,
            decimal: true,
            onDone: () => _saveNumber(
              _quota,
              ref.read(salaryControllerProvider.notifier).setQuota,
            ),
          ),
          const SizedBox(height: 12),
          _NumberField(
            controller: _allowance,
            label: strings.t('Allowance per month (NT\$)'),
            icon: Icons.add_circle_outline_rounded,
            onDone: () => _saveNumber(
              _allowance,
              ref.read(salaryControllerProvider.notifier).setAllowance,
            ),
          ),
          const SizedBox(height: 12),
          _NumberField(
            controller: _tax,
            label: strings.t('Income tax withheld per month (NT\$)'),
            icon: Icons.request_quote_outlined,
            onDone: () => _saveNumber(
              _tax,
              ref.read(salaryControllerProvider.notifier).setTax,
            ),
          ),
          const SizedBox(height: 12),
          _NumberField(
            controller: _otherDed,
            label: strings.t('Other fixed deduction per month (NT\$)'),
            icon: Icons.remove_circle_outline_rounded,
            onDone: () => _saveNumber(
              _otherDed,
              ref.read(salaryControllerProvider.notifier).setOtherDed,
            ),
          ),
          const SizedBox(height: 14),
          _InfoNote(
            icon: Icons.info_outline_rounded,
            text: strings.t(
              'The app does not calculate tax. Enter the amount shown on your payslip.',
            ),
          ),
          const SizedBox(height: 8),
          _InfoNote(
            icon: Icons.shield_moon_outlined,
            text: strings.t(
              'Insurance is LI 1,145 + NHI 710 + pension 1,374 from your slip. Your data is saved online in your account and syncs across your devices.',
            ),
          ),
        ],
      ),
    );

    final appearanceCard = AppSectionCard(
      title: strings.t('Appearance'),
      icon: Icons.palette_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<ThemeMode>(
            key: ValueKey(themeMode.name),
            initialValue: themeMode,
            decoration: InputDecoration(
              labelText: strings.t('Theme'),
              prefixIcon: const Icon(Icons.brightness_6_outlined, size: 20),
            ),
            items: [
              DropdownMenuItem(
                value: ThemeMode.system,
                child: Text(strings.t('Auto')),
              ),
              DropdownMenuItem(
                value: ThemeMode.light,
                child: Text(strings.t('Light')),
              ),
              DropdownMenuItem(
                value: ThemeMode.dark,
                child: Text(strings.t('Dark')),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                ref.read(themeModeProvider.notifier).set(value);
              }
            },
          ),
          const SizedBox(height: 18),
          Text(
            strings.t('Accent color'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final choice in accentChoices)
                _AccentSwatch(
                  color: choice.$1,
                  selected: accent.toARGB32() == choice.$1.toARGB32(),
                  onTap: () => ref.read(accentProvider.notifier).set(choice.$1),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            strings.t('Pick a color that matches your style.'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    final backupCard = AppSectionCard(
      title: strings.t('Backup'),
      icon: Icons.backup_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.t(
              'Save a copy of your days, bonuses and settings, or restore it on a new phone.',
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _downloadBackup,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text(strings.t('Download backup (.json)')),
              ),
              OutlinedButton.icon(
                onPressed: _restoreBackup,
                icon: const Icon(Icons.upload_rounded, size: 18),
                label: Text(strings.t('Restore from backup')),
              ),
            ],
          ),
          if (_backupMessage != null) ...[
            const SizedBox(height: 12),
            StatusBadge(
              label: _backupMessage!,
              icon: _backupOk
                  ? Icons.check_circle_outline_rounded
                  : Icons.error_outline_rounded,
              tone: _backupOk ? StatusTone.success : StatusTone.danger,
              expanded: true,
            ),
          ],
        ],
      ),
    );

    final accountCard = cloud.isConfigured
        ? AppSectionCard(
            title: strings.t('Account'),
            icon: Icons.account_circle_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.28,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.t('Signed in as'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        auth?.displayName ?? '',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _InfoNote(
                  icon: auth?.keep == true
                      ? Icons.cloud_done_outlined
                      : Icons.timer_outlined,
                  text: strings.t(
                    auth?.keep == true
                        ? 'This phone stays signed in and keeps a copy of your data for offline use.'
                        : 'You will be signed out when you close the app.',
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: auth == null ? null : _changePassword,
                      icon: const Icon(Icons.lock_outline, size: 18),
                      label: Text(strings.t('Change password')),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => logout(context, ref),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(strings.t('Log out')),
                    ),
                  ],
                ),
              ],
            ),
          )
        : null;

    final exportCard = AppSectionCard(
      title: strings.t('Export to Excel'),
      icon: Icons.table_view_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.t('One sheet per month plus a Summary sheet.'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.file_download_outlined, size: 18),
            label: Text(strings.t('Download Excel (.xlsx)')),
          ),
          if (_exportMessage != null) ...[
            const SizedBox(height: 12),
            StatusBadge(
              label: _exportMessage!,
              icon: _exportOk
                  ? Icons.check_circle_outline_rounded
                  : Icons.error_outline_rounded,
              tone: _exportOk ? StatusTone.success : StatusTone.danger,
              expanded: true,
            ),
          ],
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 980;
            final left = <Widget>[
              salaryCard,
              const SizedBox(height: 14),
              appearanceCard,
            ];
            final right = <Widget>[
              backupCard,
              if (accountCard != null) ...[
                const SizedBox(height: 14),
                accountCard,
              ],
              const SizedBox(height: 14),
              exportCard,
            ];

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: left,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: right,
                    ),
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...left, const SizedBox(height: 14), ...right],
            );
          },
        ),
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: scheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.onDone,
    this.decimal = false,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final VoidCallback onDone;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
      ),
      onSubmitted: (_) => onDone(),
      onEditingComplete: onDone,
    );
  }
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog({required this.onSaved});

  final VoidCallback onSaved;

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNext = true;
  bool _obscureConfirm = true;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = ref.read(stringsProvider);
    if (_next.text.length < 6) {
      setState(() {
        _message = strings.t('Password needs at least 6 characters.');
      });
      return;
    }
    if (_next.text != _confirm.text) {
      setState(() {
        _message = strings.t('Passwords do not match.');
      });
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .changePassword(current: _current.text, next: _next.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved();
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _message = strings.t(e.message);
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = strings.t('Something went wrong. Try again.');
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(strings.t('Change password')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _current,
              obscureText: _obscureCurrent,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: strings.t('Current password'),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: strings.t(_obscureCurrent ? 'Show' : 'Hide'),
                  icon: Icon(
                    _obscureCurrent
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscureCurrent = !_obscureCurrent),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _next,
              obscureText: _obscureNext,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: strings.t('New password'),
                prefixIcon: const Icon(Icons.lock_reset_outlined),
                suffixIcon: IconButton(
                  tooltip: strings.t(_obscureNext ? 'Show' : 'Hide'),
                  icon: Icon(
                    _obscureNext
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscureNext = !_obscureNext),
                ),
              ),
            ),
            const SizedBox(height: 8),
            PasswordStrengthBar(password: _next.text),
            const SizedBox(height: 12),
            TextField(
              controller: _confirm,
              obscureText: _obscureConfirm,
              autofillHints: const [AutofillHints.newPassword],
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: strings.t('Confirm new password'),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: strings.t(_obscureConfirm ? 'Show' : 'Hide'),
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 10),
              Text(
                _message!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.t('Cancel')),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(strings.t('Save password')),
        ),
      ],
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? scheme.onSurface : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 0,
                spreadRadius: 3,
              ),
          ],
        ),
        child: selected
            ? Icon(Icons.check_rounded, color: scheme.surface, size: 20)
            : null,
      ),
    );
  }
}
