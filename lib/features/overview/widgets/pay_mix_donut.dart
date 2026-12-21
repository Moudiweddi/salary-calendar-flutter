import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_locale.dart';
import '../../../core/utils/format.dart';

class _Slice {
  const _Slice(this.value, this.color);

  final double value;
  final Color color;
}

class PayMixDonut extends StatelessWidget {
  const PayMixDonut({
    super.key,
    required this.base,
    required this.extra,
    required this.bonus,
  });

  final double base;
  final double extra;
  final double bonus;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final slices = [
      _Slice(base, scheme.primary),
      _Slice(extra, scheme.tertiary),
      _Slice(bonus, scheme.secondary),
    ];

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) => SizedBox(
        width: 120,
        height: 120,
        child: CustomPaint(
          painter: _DonutPainter(
            slices,
            progress,
            scheme.onSurface.withValues(alpha: 0.10),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'NET',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.slices, this.progress, this.trackColor);

  final List<_Slice> slices;
  final double progress;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const strokeWidth = 14.0;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, track);

    final total = slices.fold(0.0, (sum, s) => sum + s.value);
    if (total <= 0) return;

    var start = -math.pi / 2;
    for (final slice in slices) {
      if (slice.value <= 0) continue;
      final sweep = slice.value / total * math.pi * 2 * progress;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = slice.color;
      canvas.drawArc(rect, start, sweep, false, paint);
      start += slice.value / total * math.pi * 2 * progress;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.slices != slices ||
      oldDelegate.trackColor != trackColor;
}

class PayMixLegend extends StatelessWidget {
  const PayMixLegend({
    super.key,
    required this.base,
    required this.extra,
    required this.bonus,
    this.strings,
  });

  final double base;
  final double extra;
  final double bonus;
  final Strings? strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = [
      (
        label: strings?.t('Base (incl. meal)') ?? 'Base (incl. meal)',
        value: base,
        color: scheme.primary,
      ),
      (
        label: strings?.t('Overtime + holiday') ?? 'Overtime + holiday',
        value: extra,
        color: scheme.tertiary,
      ),
      (
        label: strings?.t('Performance bonus') ?? 'Performance bonus',
        value: bonus,
        color: scheme.secondary,
      ),
    ];

    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: row.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    row.label,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Text(
                  fmtNumber(row.value),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
