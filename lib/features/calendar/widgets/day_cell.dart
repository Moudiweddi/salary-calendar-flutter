import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_locale.dart';
import '../../../domain/day_entry.dart';
import '../../../domain/pay_period.dart';
import '../day_visuals.dart';

/// One calendar day. Colour, icons and hour label follow the original grid.
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.date,
    required this.entry,
    required this.selected,
    required this.strings,
    required this.localeName,
    required this.onTap,
    this.focusNode,
  });

  final DateTime date;
  final DayEntry? entry;
  final bool selected;
  final Strings strings;
  final String localeName;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isToday = PayPeriod.dayKey(date) == PayPeriod.dayKey(DateTime.now());
    final isWeekend = date.weekday >= 6;

    final day = entry;
    final (workPart, leavePart) = day?.parts ?? (null, null);
    final mainType =
        workPart?.type ?? (day != null && day.isLeaveOnly ? day.work : null);
    final icons = <DayType>[
      if (workPart != null && workPart.type.showIcon) workPart.type,
      if (leavePart != null && leavePart.type.showIcon) leavePart.type,
    ];
    final accent = mainType == null ? null : colorFor(mainType);
    final hours = shortHours(entry);

    final label = StringBuffer(DateFormat.yMMMMEEEEd(localeName).format(date));
    for (final part in [workPart, leavePart]) {
      if (part == null) continue;
      label.write(', ${strings.t(part.type.label)}');
      final h = partHoursLabel(part);
      if (h.isNotEmpty) label.write(', $h');
    }

    final bg = accent == null
        ? (isWeekend
              ? scheme.secondaryContainer.withValues(alpha: 0.22)
              : scheme.surfaceContainerHighest.withValues(alpha: 0.24))
        : accent.withValues(alpha: selected ? 0.28 : 0.16);
    final borderColor = selected
        ? scheme.primary
        : accent != null
        ? accent.withValues(alpha: 0.35)
        : scheme.outlineVariant.withValues(alpha: 0.45);

    return Semantics(
      button: true,
      selected: selected,
      label: label.toString(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: selected ? 1.6 : 1),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.10),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            focusNode: focusNode,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isToday ? scheme.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${date.day}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: isToday
                                ? scheme.onPrimary
                                : scheme.onSurface,
                            fontWeight: isToday || selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (icons.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final type in icons.take(2))
                              Padding(
                                padding: const EdgeInsets.only(left: 2),
                                child: Icon(
                                  iconFor(type),
                                  size: icons.length > 1 ? 11 : 13,
                                  color: colorFor(type),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                  const Spacer(),
                  if (hours.isNotEmpty)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (accent ?? scheme.primary).withValues(
                            alpha: 0.10,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          hours,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accent ?? scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
