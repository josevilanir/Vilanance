import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'goal_ring_painter.dart';

class GoalRing extends StatelessWidget {
  const GoalRing({
    required this.progress,
    required this.size,
    required this.strokeWidth,
    super.key,
    this.child,
  });

  static const _duration = Duration(milliseconds: 600);

  final double? progress;
  final double size;
  final double strokeWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final target = progress ?? 0;
    if (MediaQuery.disableAnimationsOf(context)) return _ring(context, target);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: _duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => _ring(context, value),
    );
  }

  Widget _ring(BuildContext context, double value) {
    final c = context.colors;
    return CustomPaint(
      painter: GoalRingPainter(
        progress: value,
        strokeWidth: strokeWidth,
        color: value >= 1 ? c.positive : c.primary,
        trackColor: c.track,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: EdgeInsets.all(strokeWidth),
          child: Center(child: child),
        ),
      ),
    );
  }
}
