import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../application/home_providers.dart';

const paceBottom = 98.0;
const paceLabelGap = 8.0;

class PaceGeometry {
  PaceGeometry({
    required this.width,
    required this.top,
    required this.days,
    required Pace pace,
    required bool showPrevious,
  }) {
    final before = showPrevious ? _fit(pace.previousCurve) : const <int>[];
    final projected = pace.todayDay == null ? null : pace.projectedCents;
    final values = [0, ...pace.curve, ...before, ?projected];
    _low = values.reduce(min);
    _span = max(values.reduce(max) - _low, 1);
    curve = _offsets(pace.curve);
    previous = _offsets(before);
    projection = projected == null ? null : Offset(_x(days), _y(projected));
  }

  final double width;
  final double top;
  final int days;
  late final int _low;
  late final int _span;
  late final List<Offset> curve;
  late final List<Offset> previous;
  late final Offset? projection;

  int? dayAt(double dx) => curve.isEmpty
      ? null
      : ((dx / width * (days - 1)).round() + 1).clamp(1, curve.length);

  List<int> _fit(List<int> values) =>
      values.length > days ? [...values.take(days - 1), values.last] : values;

  double _x(int day) => (day - 1) / (days - 1) * width;

  double _y(int cents) =>
      paceBottom - (cents - _low) / _span * (paceBottom - top);

  List<Offset> _offsets(List<int> values) => [
    for (final (i, cents) in values.indexed) Offset(_x(i + 1), _y(cents)),
  ];
}

class PacePainter extends CustomPainter {
  const PacePainter(this.geometry, this.anchor, this.colors);

  static const _dash = 3.0;
  static const _dashStep = 8.0;
  static const _dotRadius = 5.0;
  static const _previousDotRadius = 3.5;
  static const _areaAlpha = 0.16;

  final PaceGeometry geometry;
  final Offset? anchor;
  final VColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      const Offset(0, paceBottom),
      Offset(size.width, paceBottom),
      _stroke(colors.divider, 1),
    );
    _previous(canvas);
    _area(canvas);
    _line(canvas, geometry.curve, _stroke(colors.primary, 3.5));
    _projection(canvas);
    _dot(canvas);
  }

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _line(Canvas canvas, List<Offset> points, Paint paint) {
    if (points.isEmpty) return;
    canvas.drawPath(Path()..addPolygon(points, false), paint);
  }

  void _previous(Canvas canvas) {
    final points = geometry.previous;
    if (points.isEmpty) return;
    _line(canvas, points, _stroke(colors.comparison, 2.5));
    canvas.drawCircle(
      points.last,
      _previousDotRadius,
      Paint()..color = colors.comparison,
    );
  }

  void _area(Canvas canvas) {
    final points = geometry.curve;
    if (points.isEmpty) return;
    final area = [
      ...points,
      Offset(points.last.dx, paceBottom),
      Offset(points.first.dx, paceBottom),
    ];
    canvas.drawPath(
      Path()..addPolygon(area, true),
      Paint()..color = colors.primary.withValues(alpha: _areaAlpha),
    );
  }

  void _projection(Canvas canvas) {
    final end = geometry.projection;
    if (end == null || geometry.curve.isEmpty) return;
    final start = geometry.curve.last;
    final length = (end - start).distance;
    final paint = _stroke(colors.primary.withValues(alpha: 0.7), 2);
    for (var at = 0.0; at < length; at += _dashStep) {
      canvas.drawLine(
        Offset.lerp(start, end, at / length)!,
        Offset.lerp(start, end, min(at + _dash, length) / length)!,
        paint,
      );
    }
  }

  void _dot(Canvas canvas) {
    final at = anchor;
    if (at == null) return;
    canvas
      ..drawLine(
        Offset(at.dx, min(at.dy + paceLabelGap, paceBottom)),
        Offset(at.dx, paceBottom),
        _stroke(colors.divider, 1),
      )
      ..drawCircle(at, _dotRadius, Paint()..color = colors.surface1)
      ..drawCircle(at, _dotRadius, _stroke(colors.primary, 2.5));
  }

  @override
  bool shouldRepaint(PacePainter old) => true;
}
