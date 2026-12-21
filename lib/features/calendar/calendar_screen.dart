import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_locale.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/day_entry.dart';
import '../../domain/pay_period.dart';
import '../../state/overview_providers.dart';
import '../../state/period_controller.dart';
import '../../shared/period_header.dart';
import 'day_visuals.dart';
import 'widgets/day_cell.dart';
import 'widgets/day_editor.dart';

/// The second screen: a 26th–25th month grid with the original day editor.
/// Tapping a day opens a modal sheet on phones and a side panel on wide screens.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime? _selected;
  PayPeriod? _shownPeriod;
  final _nodes = <String, FocusNode>{};

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  FocusNode _nodeFor(DateTime date) =>
      _nodes.putIfAbsent(PayPeriod.dayKey(date), FocusNode.new);

  /// Arrow keys move between days, like the original calendar.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => -1,
      LogicalKeyboardKey.arrowRight => 1,
      LogicalKeyboardKey.arrowUp => -7,
      LogicalKeyboardKey.arrowDown => 7,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;

    final days = ref.read(periodProvider).days;
    final selectedKey = _selected == null ? null : PayPeriod.dayKey(_selected!);
    final index = days.indexWhere((d) => PayPeriod.dayKey(d) == selectedKey);
    final target = (index < 0 ? 0 : index) + step;
    if (target < 0 || target >= days.length) return KeyEventResult.ignored;

    setState(() => _selected = days[target]);
    _nodeFor(days[target]).requestFocus();
    return KeyEventResult.handled;
  }

  Future<void> _openSheet(
    DateTime date,
    Strings strings,
    String localeName,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => DayEditor(
        key: ValueKey(PayPeriod.dayKey(date)),
        date: date,
        strings: strings,
        localeName: localeName,
        showHandle: true,
        autofocus: true,
        onDone: () => Navigator.of(context).pop(),
      ),
    );
    if (mounted) setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final period = ref.watch(periodProvider);
    if (_shownPeriod != period) {
      _shownPeriod = period;
      _selected = null;
    }

    final entries = ref.watch(salaryDataProvider).days;
    final strings = ref.watch(stringsProvider);
    final language = ref.watch(localeProvider);
    final localeName = language.labelLocale;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context);
    final days = period.days;
    final leading = days.first.weekday % 7;
    final selectedKey = _selected == null ? null : PayPeriod.dayKey(_selected!);

    final grid = Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              title: strings.t('Calendar'),
              subtitle: strings.t(
                'Tap a day to mark overtime, rest-day work, leave or a holiday.',
              ),
              icon: Icons.calendar_month_rounded,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    scheme.primaryContainer.withValues(alpha: 0.16),
                    scheme.surfaceContainerHighest.withValues(alpha: 0.18),
                    scheme.tertiaryContainer.withValues(alpha: 0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.28),
                ),
              ),
              child: Focus(
                onKeyEvent: _onKey,
                child: GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.88,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Center(
                        child: Text(
                          DateFormat(
                            'EEE',
                            localeName,
                          ).format(DateTime(2023, 1, 1 + i)),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    for (var i = 0; i < leading; i++) const SizedBox(),
                    for (final date in days)
                      DayCell(
                        date: date,
                        entry: entries[PayPeriod.dayKey(date)],
                        selected: selectedKey == PayPeriod.dayKey(date),
                        strings: strings,
                        localeName: localeName,
                        focusNode: _nodeFor(date),
                        onTap: () {
                          setState(() => _selected = date);
                          if (MediaQuery.sizeOf(context).width < 900) {
                            unawaited(_openSheet(date, strings, localeName));
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in legendTypes)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colorFor(type).withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: colorFor(type).withValues(alpha: 0.18),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(iconFor(type), size: 13, color: colorFor(type)),
                        const SizedBox(width: 6),
                        Text(
                          strings.t(type.label),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    final placeholder = AppEmptyState(
      icon: Icons.touch_app_outlined,
      title: strings.t('Select a day'),
      message: strings.t(
        'Tap a day to mark overtime, rest-day work, leave or a holiday.',
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        PeriodHeader(
          period: period,
          strings: strings,
          locale: locale,
          onPrevious: () => ref.read(periodProvider.notifier).shift(-1),
          onNext: () => ref.read(periodProvider.notifier).shift(1),
          onToday: () => ref.read(periodProvider.notifier).goToday(),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 980;
            final editor = _selected == null
                ? placeholder
                : Card(
                    child: DayEditor(
                      key: ValueKey('panel-${PayPeriod.dayKey(_selected!)}'),
                      date: _selected!,
                      strings: strings,
                      localeName: localeName,
                      onDone: () => setState(() => _selected = null),
                    ),
                  );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: grid),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: editor),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                grid,
                if (_selected == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: placeholder,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
