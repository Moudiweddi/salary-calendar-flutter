import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n/app_locale.dart';

/// Language picker used on the pre-login pages and in Settings. The persisted
/// value is the original `salaryLang` key, including its `auto` state.
class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choice = ref.watch(languageChoiceProvider);
    final strings = ref.watch(stringsProvider);
    final scheme = Theme.of(context).colorScheme;

    void changed(String? value) {
      ref.read(languageChoiceProvider.notifier).set(value ?? languageAuto);
    }

    List<DropdownMenuItem<String>> items() => [
      DropdownMenuItem<String>(
        value: languageAuto,
        child: Text(strings.t('Auto (phone language)')),
      ),
      for (final value in AppLanguage.values)
        DropdownMenuItem<String>(
          value: value.code,
          child: Text(languageLabel(value)),
        ),
    ];

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.language_rounded, size: 18, color: scheme.primary),
            const SizedBox(width: 6),
            DropdownButton<String>(
              value: choice,
              isDense: true,
              underline: const SizedBox(),
              borderRadius: BorderRadius.circular(12),
              items: items(),
              onChanged: changed,
            ),
          ],
        ),
      );
    }

    return DropdownButtonFormField<String>(
      key: ValueKey(choice),
      initialValue: choice,
      isDense: true,
      decoration: InputDecoration(
        labelText: strings.t('Language'),
        prefixIcon: const Icon(Icons.language_rounded, size: 20),
      ),
      items: items(),
      onChanged: changed,
    );
  }

  static String languageLabel(AppLanguage value) => switch (value) {
    AppLanguage.en => 'English',
    AppLanguage.fr => 'Français',
    AppLanguage.ar => 'العربية',
    AppLanguage.zh => '繁體中文',
  };
}
