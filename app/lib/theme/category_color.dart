import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Cor de uma categoria a partir do matiz OKLCH guardado em
/// `Categories.colorHue`. O protótipo usa `oklch(0.78 0.12 h)` no escuro e
/// `oklch(0.6 0.14 h)` no claro; sem matiz, cinza.
Color categoryColor(int? hue, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  if (hue == null) {
    return dark ? const Color(0xFF83868C) : const Color(0xFF8F9298);
  }
  return dark
      ? oklch(0.78, 0.12, hue.toDouble())
      : oklch(0.6, 0.14, hue.toDouble());
}

({Color background, Color foreground}) categoryBadgeColors(
  int? hue,
  Brightness brightness,
) {
  final dark = brightness == Brightness.dark;
  final h = (hue ?? 0).toDouble();
  return (
    background: oklch(
      dark ? 0.32 : 0.95,
      hue == null ? 0 : (dark ? 0.06 : 0.045),
      h,
    ),
    foreground: oklch(
      dark ? 0.86 : 0.42,
      hue == null ? 0 : (dark ? 0.10 : 0.12),
      h,
    ),
  );
}

/// OKLCH → sRGB (Björn Ottosson). Canal fora da gama é cortado em 0..1, como o
/// navegador faz ao desenhar o protótipo.
Color oklch(double lightness, double chroma, double hueDegrees) {
  final h = hueDegrees * math.pi / 180;
  final a = chroma * math.cos(h);
  final b = chroma * math.sin(h);

  double cube(double x) => x * x * x;
  final l = cube(lightness + 0.3963377774 * a + 0.2158037573 * b);
  final m = cube(lightness - 0.1055613458 * a - 0.0638541728 * b);
  final s = cube(lightness - 0.0894841775 * a - 1.2914855480 * b);

  final r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
  final g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
  final bl = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s;

  int channel(double linear) {
    final v = linear <= 0.0031308
        ? 12.92 * linear
        : 1.055 * math.pow(linear, 1 / 2.4) - 0.055;
    return (v.clamp(0.0, 1.0) * 255).round();
  }

  return Color.fromARGB(255, channel(r), channel(g), channel(bl));
}
