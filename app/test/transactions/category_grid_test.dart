import 'dart:ui' show Tristate;

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/category_badge.dart';
import 'package:vilanance/theme/tokens.dart';
import 'package:vilanance/transactions/presentation/lancar/category_grid.dart';

import '../support/app_fonts.dart';

CategoryRow _category(
  String id,
  String name, {
  String icon = 'label',
  int? hue = 150,
  CategoryNature nature = CategoryNature.expense,
  bool tracked = true,
}) => CategoryRow(
  id: id,
  name: name,
  icon: icon,
  colorHue: hue,
  nature: nature,
  tracked: tracked,
  archived: false,
  createdAt: DateTime.utc(2026),
);

BoxDecoration _foregroundDecoration(WidgetTester tester, Finder tile) {
  final boxes = tester
      .widgetList<DecoratedBox>(
        find.descendant(of: tile, matching: find.byType(DecoratedBox)),
      )
      .where((box) => box.position == DecorationPosition.foreground)
      .toList();
  expect(boxes, hasLength(1));
  return switch (boxes.single.decoration) {
    final BoxDecoration decoration => decoration,
    final other => throw TestFailure('Esperava BoxDecoration, veio $other'),
  };
}

Future<void> _pumpGrid(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 800),
  double scale = 1.0,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(brightness),
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  final tracked = <CategoryRow>[
    _category('lazer', 'Lazer', icon: 'local_activity', hue: 300),
    _category('compras', 'Compras', icon: 'shopping_bag', hue: 350),
    _category('rest', 'Restaurantes e Delivery', icon: 'restaurant', hue: 45),
    _category('mercado', 'Mercado', icon: 'shopping_cart', hue: 145),
    _category('transp', 'Transporte', icon: 'directions_car', hue: 85),
  ];

  final others = <CategoryRow>[
    _category(
      'saude',
      'Saúde',
      icon: 'medical_services',
      hue: 15,
      tracked: false,
    ),
    _category('viagem', 'Viagem', icon: 'flight', hue: 265, tracked: false),
  ];

  final income = <CategoryRow>[
    _category(
      'salario',
      'Salário',
      icon: 'payments',
      hue: 155,
      nature: CategoryNature.income,
      tracked: false,
    ),
    _category(
      'extra',
      'Freelance',
      icon: 'work',
      hue: 200,
      nature: CategoryNature.income,
      tracked: false,
    ),
  ];

  testWidgets(
    'R3.5 mantém ordem fixa das acompanhadas em 4 colunas e destaca selecionada',
    (tester) async {
      final handle = tester.ensureSemantics();
      String? selectedId;
      await _pumpGrid(
        tester,
        StatefulBuilder(
          builder: (context, setState) => CategoryGrid(
            primary: tracked,
            others: others,
            selectedId: selectedId,
            onSelected: (id) => setState(() => selectedId = id),
          ),
        ),
      );

      final tiles = <Finder>[
        for (final category in tracked)
          find.byKey(Key('category-${category.name}')),
        find.byKey(const Key('category-more')),
      ];

      final rectsBefore = <Rect>[
        for (final tile in tiles) tester.getRect(tile),
      ];
      for (var i = 0; i < 4; i++) {
        expect(rectsBefore[i].top, closeTo(rectsBefore[0].top, 0.1));
        if (i > 0) {
          expect(rectsBefore[i].left, greaterThan(rectsBefore[i - 1].left));
        }
      }
      expect(rectsBefore[4].top, greaterThan(rectsBefore[0].top));
      expect(rectsBefore[4].left, closeTo(rectsBefore[0].left, 0.1));
      expect(rectsBefore[5].top, closeTo(rectsBefore[4].top, 0.1));
      expect(rectsBefore[5].left, greaterThan(rectsBefore[4].left));

      for (final tile in tiles) {
        final badge = find.descendant(
          of: tile,
          matching: find.byType(CategoryBadge),
        );
        expect(tester.getSize(badge), const Size.square(48));
      }

      final comprasTile = find.byKey(const Key('category-Compras'));
      final lazerTile = find.byKey(const Key('category-Lazer'));
      await tester.tap(comprasTile);
      await tester.pumpAndSettle();

      expect(selectedId, 'compras');
      final rectsAfter = <Rect>[for (final tile in tiles) tester.getRect(tile)];
      for (var i = 0; i < tiles.length; i++) {
        expect(rectsAfter[i].left, closeTo(rectsBefore[i].left, 0.1));
        expect(rectsAfter[i].top, closeTo(rectsBefore[i].top, 0.1));
      }

      expect(
        _foregroundDecoration(tester, comprasTile).border,
        Border.all(color: VColors.light.primary, width: 2),
      );
      expect(
        find.descendant(
          of: comprasTile,
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(comprasTile).flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(tester.getSemantics(comprasTile).flagsCollection.isButton, isTrue);

      expect(_foregroundDecoration(tester, lazerTile).border, isNull);
      expect(
        find.descendant(
          of: lazerTile,
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsNothing,
      );
      expect(
        tester.getSemantics(lazerTile).flagsCollection.isSelected,
        Tristate.isFalse,
      );

      handle.dispose();
    },
  );

  testWidgets(
    'R3.5 Mais abre outras categorias, exibe a escolhida no lugar e reabre a lista',
    (tester) async {
      final handle = tester.ensureSemantics();
      String? selectedId;
      await _pumpGrid(
        tester,
        StatefulBuilder(
          builder: (context, setState) => CategoryGrid(
            primary: tracked,
            others: others,
            selectedId: selectedId,
            onSelected: (id) => setState(() => selectedId = id),
          ),
        ),
      );

      final moreTile = find.byKey(const Key('category-more'));
      expect(
        find.descendant(of: moreTile, matching: find.text('Mais')),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(moreTile).flagsCollection.isSelected,
        Tristate.isFalse,
      );

      await tester.tap(moreTile);
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Outras categorias')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Saúde')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Viagem')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Lazer')),
        findsNothing,
      );

      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Saúde')),
      );
      await tester.pumpAndSettle();

      expect(selectedId, 'saude');
      expect(tester.getSemantics(moreTile).label, 'Saúde, mais categorias');
      expect(
        find.descendant(of: moreTile, matching: find.text('Saúde')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: moreTile, matching: find.text('Mais')),
        findsNothing,
      );
      expect(
        _foregroundDecoration(tester, moreTile).border,
        Border.all(color: VColors.light.primary, width: 2),
      );
      expect(
        find.descendant(
          of: moreTile,
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(moreTile).flagsCollection.isSelected,
        Tristate.isTrue,
      );

      await tester.tap(moreTile);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Saúde'),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Viagem')),
      );
      await tester.pumpAndSettle();

      expect(selectedId, 'viagem');
      expect(
        find.descendant(of: moreTile, matching: find.text('Viagem')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('category-Lazer')));
      await tester.pumpAndSettle();

      expect(selectedId, 'lazer');
      expect(
        find.descendant(of: moreTile, matching: find.text('Mais')),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(moreTile).flagsCollection.isSelected,
        Tristate.isFalse,
      );

      handle.dispose();
    },
  );

  testWidgets('fechar folha de Mais sem escolher mantém seleção atual', (
    tester,
  ) async {
    final calls = <String>[];
    await _pumpGrid(
      tester,
      CategoryGrid(
        primary: tracked,
        others: others,
        selectedId: null,
        onSelected: calls.add,
      ),
    );

    await tester.tap(find.byKey(const Key('category-more')));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();

    expect(calls, isEmpty);
  });

  testWidgets('R7.6 entrada sem outras categorias não exibe botão Mais', (
    tester,
  ) async {
    String? selectedId;
    await _pumpGrid(
      tester,
      CategoryGrid(
        primary: income,
        others: const <CategoryRow>[],
        selectedId: selectedId,
        onSelected: (id) => selectedId = id,
      ),
    );

    expect(find.byKey(const Key('category-Salário')), findsOneWidget);
    expect(find.byKey(const Key('category-Freelance')), findsOneWidget);
    expect(find.byKey(const Key('category-more')), findsNothing);
    expect(find.text('Mais'), findsNothing);
  });

  testWidgets('mostra errorText em cor danger quando informado', (
    tester,
  ) async {
    await _pumpGrid(
      tester,
      CategoryGrid(
        primary: tracked,
        others: others,
        selectedId: null,
        onSelected: (_) {},
        errorText: 'Escolha a categoria',
      ),
    );

    final errorFinder = find.text('Escolha a categoria');
    expect(errorFinder, findsOneWidget);
    expect(tester.widget<Text>(errorFinder).style?.color, VColors.light.danger);
    final handle = tester.ensureSemantics();
    await tester.pump();
    expect(
      tester.getSemantics(errorFinder).flagsCollection.isLiveRegion,
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('em fonte grande reduz para 3 colunas e depois para 2 colunas', (
    tester,
  ) async {
    await _pumpGrid(
      tester,
      CategoryGrid(
        primary: tracked,
        others: others,
        selectedId: null,
        onSelected: (_) {},
      ),
      size: const Size(320, 900),
      scale: 1.3,
    );

    final firstTop130 = tester.getTopLeft(
      find.byKey(const Key('category-Lazer')),
    );
    final thirdTop130 = tester.getTopLeft(
      find.byKey(const Key('category-Restaurantes e Delivery')),
    );
    final fourthTop130 = tester.getTopLeft(
      find.byKey(const Key('category-Mercado')),
    );
    expect(thirdTop130.dy, closeTo(firstTop130.dy, 0.1));
    expect(fourthTop130.dy, greaterThan(firstTop130.dy));
    expect(fourthTop130.dx, closeTo(firstTop130.dx, 0.1));

    await _pumpGrid(
      tester,
      CategoryGrid(
        primary: tracked,
        others: others,
        selectedId: null,
        onSelected: (_) {},
      ),
      size: const Size(320, 900),
      scale: 2.0,
    );

    final firstTop200 = tester.getTopLeft(
      find.byKey(const Key('category-Lazer')),
    );
    final secondTop200 = tester.getTopLeft(
      find.byKey(const Key('category-Compras')),
    );
    final thirdTop200 = tester.getTopLeft(
      find.byKey(const Key('category-Restaurantes e Delivery')),
    );
    expect(secondTop200.dy, closeTo(firstTop200.dy, 0.1));
    expect(thirdTop200.dy, greaterThan(firstTop200.dy));
    expect(thirdTop200.dx, closeTo(firstTop200.dx, 0.1));
    expect(tester.takeException(), isNull);
  });

  for (final (width, scale) in const [
    (320.0, 1.0),
    (320.0, 1.3),
    (320.0, 2.0),
    (360.0, 1.0),
    (360.0, 1.15),
  ]) {
    for (final selected in ['lazer', 'rest']) {
      testWidgets(
        'nome inteiro em $width dp a $scale com $selected selecionada',
        (tester) async {
          await _pumpGrid(
            tester,
            CategoryGrid(
              primary: tracked,
              others: others,
              selectedId: selected,
              onSelected: (_) {},
            ),
            size: Size(width, 900),
            scale: scale,
          );

          for (final name in ['Lazer', 'Restaurantes e Delivery']) {
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.byKey(Key('category-$name')),
                matching: find.text(name),
              ),
            );
            expect(paragraph.didExceedMaxLines, isFalse, reason: name);
            expect(
              paragraph.getBoxesForSelection(
                TextSelection(
                  baseOffset: 0,
                  extentOffset: name.split(' ').first.length,
                ),
              ),
              hasLength(1),
              reason: name,
            );
          }

          final target = tester.getSize(
            find.descendant(
              of: find.byKey(const Key('category-Lazer')),
              matching: find.byType(InkWell),
            ),
          );
          expect(target.width, greaterThanOrEqualTo(44));
          expect(target.height, greaterThanOrEqualTo(44));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
