import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/categories/application/categories_service.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/category_badge.dart';
import 'package:vilanance/theme/category_color.dart';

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

BoxDecoration _badgeDecoration(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(
      of: find.byType(CategoryBadge),
      matching: find.byType(DecoratedBox),
    ),
  );
  return switch (box.decoration) {
    final BoxDecoration d => d,
    final other => throw TestFailure('Esperava BoxDecoration, veio $other'),
  };
}

Future<void> _pumpBadge(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(brightness),
      home: Scaffold(body: Center(child: child)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'resolve todos os ícones de systemCategoryAppearance e userCategoryIcon',
    (tester) async {
      for (final entry in systemCategoryAppearance.entries) {
        final (iconName, hue) = entry.value;
        expect(
          categoryIcons.containsKey(iconName),
          isTrue,
          reason: '${entry.key.name} ($iconName)',
        );
        await _pumpBadge(tester, CategoryBadge(icon: iconName, hue: hue));
        final rendered = tester.widget<Icon>(
          find.descendant(
            of: find.byType(CategoryBadge),
            matching: find.byType(Icon),
          ),
        );
        expect(rendered.icon, categoryIcons[iconName]);
        expect(rendered.icon, isNot(Icons.category_rounded));
      }

      expect(categoryIcons[userCategoryIcon], Icons.label_rounded);
      await _pumpBadge(
        tester,
        const CategoryBadge(icon: userCategoryIcon, hue: 150),
      );
      final userRendered = tester.widget<Icon>(
        find.descendant(
          of: find.byType(CategoryBadge),
          matching: find.byType(Icon),
        ),
      );
      expect(userRendered.icon, Icons.label_rounded);
    },
  );

  testWidgets('nome nulo ou desconhecido usa Icons.category_rounded', (
    tester,
  ) async {
    for (final name in <String?>[null, '', 'inexistente']) {
      await _pumpBadge(tester, CategoryBadge(icon: name, hue: 200));
      final rendered = tester.widget<Icon>(
        find.descendant(
          of: find.byType(CategoryBadge),
          matching: find.byType(Icon),
        ),
      );
      expect(rendered.icon, Icons.category_rounded, reason: '$name');
    }
  });

  testWidgets(
    'quadrado com raio de 35%, ícone de 50% e fora da árvore de acessibilidade',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await _pumpBadge(
          tester,
          Semantics(
            container: true,
            explicitChildNodes: true,
            label: 'Pai',
            child: const CategoryBadge(icon: 'restaurant', hue: 75),
          ),
        );
        expect(tester.getSize(find.byType(CategoryBadge)), const Size(40, 40));
        expect(
          _badgeDecoration(tester).borderRadius,
          BorderRadius.circular(14),
        );
        final iconFinder = find.descendant(
          of: find.byType(CategoryBadge),
          matching: find.byType(Icon),
        );
        final defaultIcon = tester.widget<Icon>(iconFinder);
        expect(defaultIcon.size, 20);
        final exclude = tester.widget<ExcludeSemantics>(
          find
              .descendant(
                of: find.byType(CategoryBadge),
                matching: find.byType(ExcludeSemantics),
              )
              .first,
        );
        expect(exclude.excluding, isTrue);
        final parentSemantics = tester.getSemantics(
          find.bySemanticsLabel('Pai'),
        );
        expect(parentSemantics.label, 'Pai');
        expect(parentSemantics.childrenCount, 0);
        expect(
          find.descendant(
            of: find.byType(CategoryBadge),
            matching: find.bySemanticsLabel(RegExp('.+')),
          ),
          findsNothing,
        );

        await _pumpBadge(
          tester,
          const CategoryBadge(icon: 'flight', hue: 265, size: 80),
        );
        expect(tester.getSize(find.byType(CategoryBadge)), const Size(80, 80));
        expect(
          _badgeDecoration(tester).borderRadius,
          BorderRadius.circular(28),
        );
        final customIcon = tester.widget<Icon>(iconFinder);
        expect(customIcon.size, 40);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('aplica cores oklch no claro, escuro e com hue nulo', (
    tester,
  ) async {
    await _pumpBadge(
      tester,
      const CategoryBadge(icon: 'shopping_cart', hue: 150),
    );
    expect(_badgeDecoration(tester).color, oklch(0.95, 0.045, 150));
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.byType(CategoryBadge),
              matching: find.byType(Icon),
            ),
          )
          .color,
      oklch(0.42, 0.12, 150),
    );

    await _pumpBadge(
      tester,
      const CategoryBadge(icon: 'shopping_cart', hue: 150),
      brightness: Brightness.dark,
    );
    expect(_badgeDecoration(tester).color, oklch(0.32, 0.06, 150));
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.byType(CategoryBadge),
              matching: find.byType(Icon),
            ),
          )
          .color,
      oklch(0.86, 0.10, 150),
    );

    await _pumpBadge(tester, const CategoryBadge(icon: 'percent', hue: null));
    expect(_badgeDecoration(tester).color, oklch(0.95, 0, 0));
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.byType(CategoryBadge),
              matching: find.byType(Icon),
            ),
          )
          .color,
      oklch(0.42, 0, 0),
    );

    await _pumpBadge(
      tester,
      const CategoryBadge(icon: 'percent', hue: null),
      brightness: Brightness.dark,
    );
    expect(_badgeDecoration(tester).color, oklch(0.32, 0, 0));
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.byType(CategoryBadge),
              matching: find.byType(Icon),
            ),
          )
          .color,
      oklch(0.86, 0, 0),
    );
  });

  test(
    'contraste entre ícone e fundo é de pelo menos 3:1 nos matizes 0..359 e nulo',
    () {
      for (final brightness in Brightness.values) {
        for (var hue = 0; hue < 360; hue++) {
          final (:background, :foreground) = categoryBadgeColors(
            hue,
            brightness,
          );
          expect(
            _contrast(foreground, background),
            greaterThanOrEqualTo(3.0),
            reason: 'hue $hue $brightness',
          );
        }
        final (:background, :foreground) = categoryBadgeColors(
          null,
          brightness,
        );
        expect(
          _contrast(foreground, background),
          greaterThanOrEqualTo(3.0),
          reason: 'hue null $brightness',
        );
      }
    },
  );
}
