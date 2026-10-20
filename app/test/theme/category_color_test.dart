import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/theme/category_color.dart';

/// Distância por canal entre duas cores, em 0..255.
int _maxChannelDiff(Color a, Color b) => [
  ((a.r - b.r) * 255).round().abs(),
  ((a.g - b.g) * 255).round().abs(),
  ((a.b - b.b) * 255).round().abs(),
].reduce((x, y) => x > y ? x : y);

void main() {
  test('reproduz as cores de categoria do protótipo (±2 por canal)', () {
    final cases = <(int, Brightness, Color)>[
      (150, Brightness.dark, const Color(0xFF7CCD8E)), // Mercado
      (300, Brightness.dark, const Color(0xFFC3A5F9)), // Lazer
      (230, Brightness.dark, const Color(0xFF59C5F5)), // Transporte
      (150, Brightness.light, const Color(0xFF319751)),
      (265, Brightness.light, const Color(0xFF567CD3)), // Viagem
    ];
    for (final (hue, brightness, expected) in cases) {
      expect(
        _maxChannelDiff(categoryColor(hue, brightness), expected),
        lessThanOrEqualTo(2),
        reason: 'hue $hue $brightness',
      );
    }
  });

  test('categoria sem matiz é cinza', () {
    expect(categoryColor(null, Brightness.dark), const Color(0xFF83868C));
    expect(categoryColor(null, Brightness.light), const Color(0xFF8F9298));
  });
}
