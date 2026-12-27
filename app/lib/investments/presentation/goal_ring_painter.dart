import 'dart:math';

import 'package:flutter/material.dart';

class GoalRingPainter extends CustomPainter {
  const GoalRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  static const _fullTurn = 2 * pi;
  static const _openGapInStrokes = 1.5;

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(strokeWidth / 2);
    canvas.drawArc(ring, 0, _fullTurn, false, _stroke(trackColor));
    if (progress <= 0) return;
    canvas.drawArc(
      ring,
      -pi / 2,
      sweepFor(ring.width / 2),
      false,
      _stroke(color),
    );
  }

  double sweepFor(double radius) {
    if (progress >= 1) return _fullTurn;
    final widestOpen = _fullTurn - _openGapInStrokes * strokeWidth / radius;
    return min(progress * _fullTurn, widestOpen);
  }

  Paint _stroke(Color color) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = strokeWidth;

  @override
  bool shouldRepaint(GoalRingPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.color != color ||
      old.trackColor != trackColor;
}
