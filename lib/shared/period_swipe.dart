import 'package:flutter/widgets.dart';

/// Horizontal swipe navigation from the original app. A drag of more than 70
/// pixels moves to the next/previous pay period, or to the next/previous year
/// when the Year tab is active. The direction is flipped in RTL languages.
class PeriodSwipe extends StatefulWidget {
  const PeriodSwipe({
    super.key,
    required this.child,
    required this.enabled,
    required this.rtl,
    required this.onPrevious,
    required this.onNext,
  });

  final Widget child;
  final bool enabled;
  final bool rtl;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  State<PeriodSwipe> createState() => _PeriodSwipeState();
}

class _PeriodSwipeState extends State<PeriodSwipe> {
  Offset? _start;
  Offset? _end;

  void _startDrag(DragStartDetails details) {
    _start = details.globalPosition;
    _end = details.globalPosition;
  }

  void _updateDrag(DragUpdateDetails details) {
    _end = details.globalPosition;
  }

  void _endDrag(DragEndDetails details) {
    final start = _start;
    final end = _end;
    _start = null;
    _end = null;
    if (!widget.enabled || start == null || end == null) return;

    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    if (dx.abs() <= 70 || dx.abs() <= dy.abs() * 1.6) return;

    final forward = (dx < 0) != widget.rtl;
    if (forward) {
      widget.onNext();
    } else {
      widget.onPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.deferToChild,
      onHorizontalDragStart: _startDrag,
      onHorizontalDragUpdate: _updateDrag,
      onHorizontalDragEnd: _endDrag,
      child: widget.child,
    );
  }
}
