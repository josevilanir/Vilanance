import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/theme/tokens.dart';

const _minTextContrast = 4.5;
const _minBorderContrast = 3.0;

double _luminance(Color color) {
  double linear(double channel) => channel <= 0.04045
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * linear(color.r) +
      0.7152 * linear(color.g) +
      0.0722 * linear(color.b);
}

double _contrast(Color a, Color b) {
  final first = _luminance(a);
  final second = _luminance(b);
  return (math.max(first, second) + 0.05) / (math.min(first, second) + 0.05);
}

Map<String, Color> _surfaces(VColors c) => {
  'page': c.page,
  'surface1': c.surface1,
  'surface2': c.surface2,
};

Map<String, Color> _swiftColor(String source, String name) {
  final match = RegExp(
    'static let $name = dynamic\\(dark: 0x([0-9A-F]{6}), '
    'light: 0x([0-9A-F]{6})\\)',
  ).firstMatch(source)!;
  Color parse(String hex) => Color(0xFF000000 | int.parse(hex, radix: 16));
  return {'dark': parse(match[1]!), 'light': parse(match[2]!)};
}

void main() {
  const palettes = {'claro': VColors.light, 'escuro': VColors.dark};

  for (final MapEntry(key: mode, value: c) in palettes.entries) {
    final texts = {
      'text': c.text,
      'textVariant': c.textVariant,
      'primary': c.primary,
      'positive': c.positive,
      'warning': c.warning,
      'danger': c.danger,
    };

    test('texto tem contraste de 4,5:1 nas três superfícies ($mode)', () {
      for (final MapEntry(key: ink, value: color) in texts.entries) {
        for (final MapEntry(key: surface, value: back) in _surfaces(
          c,
        ).entries) {
          expect(
            _contrast(color, back),
            greaterThanOrEqualTo(_minTextContrast),
            reason: '$ink sobre $surface',
          );
        }
      }
    });

    test('comparison tem contraste de 4,5:1 sobre surface1 ($mode)', () {
      expect(
        _contrast(c.comparison, c.surface1),
        greaterThanOrEqualTo(_minTextContrast),
      );
    });

    test('onPrimary tem contraste de 4,5:1 sobre primary ($mode)', () {
      expect(
        _contrast(c.onPrimary, c.primary),
        greaterThanOrEqualTo(_minTextContrast),
      );
    });

    test('borda de campo tem contraste de 3:1 nas superfícies ($mode)', () {
      for (final MapEntry(key: surface, value: back) in _surfaces(c).entries) {
        expect(
          _contrast(c.outline, back),
          greaterThanOrEqualTo(_minBorderContrast),
          reason: 'outline sobre $surface',
        );
      }
    });
  }

  List<Color> paletteOf(VColors c) => [
    c.page,
    c.surface1,
    c.surface2,
    c.divider,
    c.outline,
    c.text,
    c.textVariant,
    c.primary,
    c.onPrimary,
    c.positive,
    c.warning,
    c.danger,
  ];

  test('a paleta clara é a da direção Calmo', () {
    expect(paletteOf(VColors.light), const [
      Color(0xFFF6F5F1),
      Color(0xFFFFFFFF),
      Color(0xFFFFFFFF),
      Color(0xFFE9E7E0),
      Color(0xFF7F8580),
      Color(0xFF1B1F1D),
      Color(0xFF5E6561),
      Color(0xFF0F6B5C),
      Color(0xFFFFFFFF),
      Color(0xFF0A7048),
      Color(0xFF8A5A0B),
      Color(0xFFB83A33),
    ]);
  });

  test('a paleta escura é a da direção Calmo', () {
    expect(paletteOf(VColors.dark), const [
      Color(0xFF0F1211),
      Color(0xFF171B1A),
      Color(0xFF1E2322),
      Color(0xFF242A28),
      Color(0xFF6B7571),
      Color(0xFFEDF1EF),
      Color(0xFFA4ADA9),
      Color(0xFF8AB0A7),
      Color(0xFF04201A),
      Color(0xFF5FD39C),
      Color(0xFFEBBB62),
      Color(0xFFFF8F86),
    ]);
  });

  List<Color> budgetFillsOf(VColors c) => [
    c.track,
    c.warningFill,
    c.dangerFill,
  ];

  test('comparison muda com copyWith e chega ao outro tema no lerp', () {
    const color = Color(0xFF123456);
    expect(VColors.light.copyWith(comparison: color).comparison, color);
    expect(VColors.light.copyWith().comparison, VColors.light.comparison);
    expect(
      VColors.light.lerp(VColors.dark, 1).comparison,
      VColors.dark.comparison,
    );
  });

  test('trilho e preenchimentos da barra têm cores próprias', () {
    expect(budgetFillsOf(VColors.light), const [
      Color(0xFFECEAE3),
      Color(0xFFD99A2B),
      Color(0xFFD4524A),
    ]);
    expect(budgetFillsOf(VColors.dark), const [
      Color(0xFF262D2B),
      Color(0xFFE0A63F),
      Color(0xFFE5675E),
    ]);
  });

  test('copyWith troca e preserva os preenchimentos da barra', () {
    const track = Color(0xFF123456);
    const warningFill = Color(0xFF234567);
    const dangerFill = Color(0xFF345678);

    final changed = VColors.light.copyWith(
      track: track,
      warningFill: warningFill,
      dangerFill: dangerFill,
    );

    expect(budgetFillsOf(changed), const [track, warningFill, dangerFill]);
    expect(
      budgetFillsOf(VColors.light.copyWith()),
      budgetFillsOf(VColors.light),
    );
  });

  test('lerp leva os preenchimentos da barra até o outro tema', () {
    expect(
      budgetFillsOf(VColors.light.lerp(VColors.dark, 0)),
      budgetFillsOf(VColors.light),
    );
    expect(
      budgetFillsOf(VColors.light.lerp(VColors.dark, 1)),
      budgetFillsOf(VColors.dark),
    );
  });

  test('R13.3 a cobertura do iOS usa page e text de VColors', () {
    final source = File('ios/Runner/PrivacyCover.swift').readAsStringSync();

    expect(_swiftColor(source, 'background'), {
      'dark': VColors.dark.page,
      'light': VColors.light.page,
    });
    expect(_swiftColor(source, 'foreground'), {
      'dark': VColors.dark.text,
      'light': VColors.light.text,
    });
  });
}
