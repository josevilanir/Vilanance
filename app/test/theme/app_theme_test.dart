import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/tokens.dart';

Future<void> _pumpChips(WidgetTester tester, Brightness brightness) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(brightness),
      home: Scaffold(
        body: Column(
          children: [
            ChoiceChip(
              label: const Text('choice solto'),
              selected: false,
              onSelected: (_) {},
            ),
            ChoiceChip(
              label: const Text('choice marcado'),
              selected: true,
              onSelected: (_) {},
            ),
            FilterChip(
              label: const Text('filter solto'),
              selected: false,
              onSelected: (_) {},
            ),
            FilterChip(
              label: const Text('filter marcado'),
              selected: true,
              onSelected: (_) {},
            ),
          ],
        ),
      ),
    ),
  );
}

TextStyle _paintedStyle(WidgetTester tester, String label) {
  final richText = tester.widget<RichText>(
    find.descendant(of: find.text(label), matching: find.byType(RichText)),
  );
  return richText.text.style!;
}

void main() {
  for (final brightness in Brightness.values) {
    final c = brightness == Brightness.dark ? VColors.dark : VColors.light;

    testWidgets('chip solto pinta o rótulo com a cor do texto ($brightness)', (
      tester,
    ) async {
      await _pumpChips(tester, brightness);

      for (final label in ['choice solto', 'filter solto']) {
        final style = _paintedStyle(tester, label);
        expect(style.color, c.text, reason: label);
        expect(style.fontSize, isNotNull, reason: label);
      }
    });

    testWidgets(
      'chip marcado pinta o rótulo com a cor primária ($brightness)',
      (tester) async {
        await _pumpChips(tester, brightness);

        for (final label in ['choice marcado', 'filter marcado']) {
          final style = _paintedStyle(tester, label);
          expect(style.color, c.primary, reason: label);
          expect(style.fontSize, isNotNull, reason: label);
        }
      },
    );

    testWidgets('chip de escolha marcado fica em negrito ($brightness)', (
      tester,
    ) async {
      await _pumpChips(tester, brightness);

      final style = _paintedStyle(tester, 'choice marcado');
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, c.primary);
    });
  }
}
