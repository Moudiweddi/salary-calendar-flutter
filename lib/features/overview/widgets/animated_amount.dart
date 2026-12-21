import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/format.dart';

/// Count-up amount with the same ease-out curve as the web app.
class AnimatedAmount extends ConsumerStatefulWidget {
  const AnimatedAmount({
    super.key,
    required this.value,
    this.prefix = 'NT\$ ',
    this.style,
  });

  final double value;
  final String prefix;
  final TextStyle? style;

  @override
  ConsumerState<AnimatedAmount> createState() => _AnimatedAmountState();
}

class _AnimatedAmountState extends ConsumerState<AnimatedAmount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _from = 0;
  double _displayed = 0;

  @override
  void initState() {
    super.initState();
    _displayed = widget.value;
    _from = widget.value;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void didUpdateWidget(AnimatedAmount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = _displayed;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return Text(widget.prefix + fmtNumber(widget.value), style: widget.style);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        _displayed = _from + (widget.value - _from) * t;
        return Text(widget.prefix + fmtNumber(_displayed), style: widget.style);
      },
    );
  }
}
