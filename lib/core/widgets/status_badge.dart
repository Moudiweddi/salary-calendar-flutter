import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum StatusTone { success, warning, danger, info, neutral }

/// Reusable semantic badge. Use [expanded] for full-width status messages.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.icon,
    this.tone = StatusTone.neutral,
    this.color,
    this.expanded = false,
  });

  final String label;
  final IconData? icon;
  final StatusTone tone;
  final Color? color;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semantic;
    final c =
        color ??
        switch (tone) {
          StatusTone.success => semantic.success,
          StatusTone.warning => semantic.warning,
          StatusTone.danger => semantic.danger,
          StatusTone.info => semantic.info,
          StatusTone.neutral => scheme.primary,
        };

    // Text uses onSurface for contrast; the tone color carries the meaning via
    // the icon, tint and border.
    final text = Text(
      label,
      style: theme.textTheme.labelMedium?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
    );

    return Container(
      padding: expanded
          ? const EdgeInsets.all(12)
          : const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: expanded ? 0.10 : 0.12),
        borderRadius: BorderRadius.circular(expanded ? 12 : 999),
        border: Border.all(color: c.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: expanded ? 16 : 14, color: c),
            const SizedBox(width: 8),
          ],
          if (expanded) Expanded(child: text) else text,
        ],
      ),
    );
  }
}
