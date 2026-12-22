import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/tokens.dart';
import 'package:vilanance/theme/v_card.dart';

BoxDecoration _cardDecoration(WidgetTester tester) {
  final container = tester.widget<Container>(
    find.descendant(of: find.byType(VCard), matching: find.byType(Container)),
  );
  return switch (container.decoration) {
    final BoxDecoration d => d,
    final other => throw TestFailure('Esperava BoxDecoration, veio $other'),
  };
}

Future<void> _pumpCard(
  WidgetTester tester,
  VCard card, {
  Brightness brightness = Brightness.light,
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildTheme(brightness),
    home: Scaffold(body: Center(child: card)),
  ),
);

void main() {
  testWidgets(
    'no claro usa surface1, borda divider, VRadius.card e 2 sombras',
    (tester) async {
      const c = VColors.light;
      await _pumpCard(tester, const VCard(child: Text('bloco')));

      final decoration = _cardDecoration(tester);
      expect(decoration.color, c.surface1);
      expect(decoration.border, Border.all(color: c.divider));
      expect(decoration.borderRadius, BorderRadius.circular(VRadius.card));
      expect(decoration.boxShadow, [
        BoxShadow(
          color: c.text.withValues(alpha: 0.04),
          offset: const Offset(0, 1),
          blurRadius: 2,
        ),
        BoxShadow(
          color: c.text.withValues(alpha: 0.06),
          offset: const Offset(0, 10),
          blurRadius: 28,
        ),
      ]);

      final cardRect = tester.getRect(find.byType(VCard));
      final textRect = tester.getRect(find.text('bloco'));
      expect(textRect.left - cardRect.left, 21);
      expect(textRect.top - cardRect.top, 21);
    },
  );

  testWidgets(
    'no escuro usa surface1, borda divider, sem sombras e aceita padding',
    (tester) async {
      const c = VColors.dark;
      await _pumpCard(
        tester,
        const VCard(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text('bloco'),
        ),
        brightness: Brightness.dark,
      );

      final decoration = _cardDecoration(tester);
      expect(decoration.color, c.surface1);
      expect(decoration.border, Border.all(color: c.divider));
      expect(decoration.borderRadius, BorderRadius.circular(VRadius.card));
      expect(decoration.boxShadow ?? const <BoxShadow>[], isEmpty);

      final cardRect = tester.getRect(find.byType(VCard));
      final textRect = tester.getRect(find.text('bloco'));
      expect(textRect.left - cardRect.left, 13);
      expect(textRect.top - cardRect.top, 9);
    },
  );

  testWidgets('toque num filho pinta o efeito dentro do card, sem vazar', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      VCard(
        padding: EdgeInsets.zero,
        child: InkWell(onTap: () {}, child: const Text('linha')),
      ),
    );

    final ink = tester.widget<Material>(
      find.descendant(of: find.byType(VCard), matching: find.byType(Material)),
    );
    expect(ink.type, MaterialType.transparency);
    expect(ink.clipBehavior, Clip.antiAlias);
    expect(ink.borderRadius, BorderRadius.circular(VRadius.card - 1));
  });
}
