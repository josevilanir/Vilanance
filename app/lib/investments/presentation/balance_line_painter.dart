import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class BalanceLinePainter extends CustomPainter {
  const BalanceLinePainter({
    required this.balances,
    required this.color,
    required this.baselineColor,
  });

  static const _lineWidth = 2.5;
  static const _dotRadius = 4.0;

  final List<int> balances;
  final Color color;
  final Color baselineColor;

  int get _low => min(0, balances.reduce(min));

  int get _high => max(0, balances.reduce(max));

  double _y(int cents, Size size) =>
      _dotRadius +
      (_high - cents) / max(_high - _low, 1) * (size.height - 2 * _dotRadius);

  List<Offset> pointsFor(Size size) {
    final step = (size.width - 2 * _dotRadius) / (balances.length - 1);
    return [
      for (final (i, cents) in balances.indexed)
        Offset(_dotRadius + i * step, _y(cents, size)),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final points = pointsFor(size);
    final zero = _y(0, size);
    canvas
      ..drawLine(
        Offset(0, zero),
        Offset(size.width, zero),
        Paint()..color = baselineColor,
      )
      ..drawPath(
        Path()..addPolygon(points, false),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = _lineWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(points.last, _dotRadius, Paint()..color = color);
  }

  @override
  bool shouldRepaint(BalanceLinePainter old) =>
      !listEquals(old.balances, balances) ||
      old.color != color ||
      old.baselineColor != baselineColor;
}
