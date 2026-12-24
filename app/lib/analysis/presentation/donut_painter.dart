import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class DonutGeometry {
  DonutGeometry({required this.side, required List<int> values}) {
    final total = values.fold(0, (sum, v) => sum + v);
    var sum = 0;
    slices = [for (final v in values) _slice(v, total, (sum += v) - v)];
  }

  static const thickness = 32.0;
  static const selectedThickness = 40.0;
  static const _touchThickness = 44.0;

  final double side;
  late final List<({double start, double share})> slices;

  double get radius => (side - selectedThickness) / 2;

  Offset get center => Offset(side / 2, side / 2);

  static ({double start, double share}) _slice(
    int value,
    int total,
    int before,
  ) => (start: before / total, share: value / total);

  int? sliceAt(Offset position) {
    final offset = position - center;
    if ((offset.distance - radius).abs() > _touchThickness / 2) return null;
    final turn = (atan2(offset.dx, -offset.dy) / (2 * pi)) % 1;
    final index = slices.lastIndexWhere((s) => s.start <= turn);
    return index < 0 ? null : index;
  }
}

class DonutPainter extends CustomPainter {
  const DonutPainter({
    required this.values,
    required this.colors,
    required this.selected,
    required this.emptyColor,
  });

  static const _gap = 2.0;

  final List<int> values;
  final List<Color> colors;
  final int? selected;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = DonutGeometry(side: size.width, values: values);
    final ring = Rect.fromCircle(
      center: geometry.center,
      radius: geometry.radius,
    );
    if (values.isEmpty) {
      canvas.drawArc(ring, 0, 2 * pi, false, _stroke(emptyColor));
      return;
    }
    final gap = values.length == 1 ? 0.0 : _gap / geometry.radius;
    for (final (i, slice) in geometry.slices.indexed) {
      final sweep = slice.share * 2 * pi;
      canvas.drawArc(
        ring,
        slice.start * 2 * pi - pi / 2,
        sweep - min(gap, sweep / 2),
        false,
        _stroke(
          colors[i],
          i == selected
              ? DonutGeometry.selectedThickness
              : DonutGeometry.thickness,
        ),
      );
    }
  }

  Paint _stroke(Color color, [double width = DonutGeometry.thickness]) =>
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width;

  @override
  bool shouldRepaint(DonutPainter old) =>
      old.selected != selected ||
      old.emptyColor != emptyColor ||
      !listEquals(old.values, values) ||
      !listEquals(old.colors, colors);
}
