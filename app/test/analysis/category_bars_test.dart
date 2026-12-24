import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/analysis/presentation/category_bars.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/category_badge.dart';
import 'package:vilanance/theme/category_color.dart';
import 'package:vilanance/theme/components.dart';
import 'package:vilanance/theme/tokens.dart';

import '../support/app_fonts.dart';

CategoryRow _category(String id, String name, int hue) => CategoryRow(
  id: id,
  name: name,
  icon: 'restaurant',
  colorHue: hue,
  nature: CategoryNature.expense,
  tracked: true,
  archived: false,
  createdAt: DateTime.utc(2026),
);

final _categories = {
  'food': _category('food', 'Restaurantes e Delivery', 30),
  'fun': _category('fun', 'Lazer', 200),
  'shop': _category('shop', 'Compras', 100),
};

const _food = CategoryBarEntry(
  categoryId: 'food',
  cents: 80000,
  limitCents: 60000,
);
const _fun = CategoryBarEntry(categoryId: 'fun', cents: 0, limitCents: 40000);
const _shop = CategoryBarEntry(categoryId: 'shop', cents: -5000);
const _none = CategoryBarEntry(categoryId: null, cents: 20000);
const _entries = [_fun, _food, _shop, _none];

Future<void> _pump(
  WidgetTester tester, {
  List<CategoryBarEntry> entries = _entries,
  CategoryBarEntry? selected,
  List<CategoryBarEntry>? taps,
  bool discreet = false,
  Brightness brightness = Brightness.light,
  double width = 412,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width * 3, 915 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(brightness),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: CategoryBars(
                entries: entries,
                categories: _categories,
                selected: selected,
                onSelected: (entry) => taps?.add(entry),
                discreet: discreet,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _row(String? id) => find.byKey(ValueKey(('category-bar', id)));

Finder _bar(String? id) =>
    find.descendant(of: _row(id), matching: find.byType(BudgetBar));

Finder _mark(String? id) => find.descendant(
  of: _row(id),
  matching: find.byKey(const ValueKey('limit-mark')),
);

double _fillWidth(WidgetTester tester, String? id) => tester
    .getSize(
      find.descendant(of: _bar(id), matching: find.byType(DecoratedBox)).first,
    )
    .width;

double _markAt(WidgetTester tester, String id) =>
    (tester.getCenter(_mark(id)).dx - tester.getTopLeft(_bar(id)).dx) /
    tester.getSize(_bar(id)).width;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('R10.3 teto sem base diz que aguarda entradas', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      entries: const [
        CategoryBarEntry(categoryId: 'fun', cents: 0, awaitingBase: true),
        _food,
      ],
    );

    Finder waiting(String id) => find.descendant(
      of: _row(id),
      matching: find.text('Aguardando entradas'),
    );
    expect(waiting('fun'), findsOneWidget);
    expect(waiting('food'), findsNothing);
    expect(_mark('fun'), findsNothing);
    expect(
      tester.getSemantics(_row('fun')).label,
      r'Lazer, R$ 0,00, Aguardando entradas',
    );
    handle.dispose();
  });

  testWidgets('tocar em cada barra devolve a categoria certa', (tester) async {
    final taps = <CategoryBarEntry>[];
    await _pump(tester, taps: taps);

    for (final entry in _entries) {
      await tester.tap(_bar(entry.categoryId));
    }

    expect(taps, _entries);
  });

  testWidgets('mantém a ordem recebida, com badge, nome e valor', (
    tester,
  ) async {
    await _pump(tester);

    final tops = [
      for (final entry in _entries)
        tester.getTopLeft(_row(entry.categoryId)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.byType(CategoryBadge), findsNWidgets(4));
    expect(find.text('Sem categoria'), findsOneWidget);
    expect(find.text('R\$ 800,00'), findsOneWidget);
    expect(find.text('R\$ 0,00'), findsOneWidget);
    expect(find.text('-R\$ 50,00'), findsOneWidget);
  });

  testWidgets('as barras dividem a mesma escala; zero e negativo vazios', (
    tester,
  ) async {
    await _pump(tester);

    final full = tester.getSize(_bar('food')).width;
    expect(_fillWidth(tester, 'food'), closeTo(full, 0.1));
    expect(_fillWidth(tester, null), closeTo(full / 4, 0.1));
    expect(_fillWidth(tester, 'fun'), 0);
    expect(_fillWidth(tester, 'shop'), 0);
  });

  testWidgets('a marca do limite fica na escala comum, só onde há limite', (
    tester,
  ) async {
    await _pump(tester);

    expect(_markAt(tester, 'food'), closeTo(0.75, 0.01));
    expect(_markAt(tester, 'fun'), closeTo(0.5, 0.01));
    expect(_mark('shop'), findsNothing);
    expect(_mark(null), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('a marca tem 1 dp de fundo de cada lado no '
        '${brightness.name}', (tester) async {
      await _pump(tester, brightness: brightness);
      final colors = brightness == Brightness.dark
          ? VColors.dark
          : VColors.light;
      final boxes = find.descendant(
        of: _mark('food'),
        matching: find.byType(ColoredBox),
      );

      expect(
        [for (final box in tester.widgetList<ColoredBox>(boxes)) box.color],
        [colors.page, colors.text],
      );
      final outline = tester.getRect(boxes.first);
      final line = tester.getRect(boxes.last);
      expect(line.width, closeTo(2, 0.01));
      expect(line.left - outline.left, closeTo(1, 0.01));
      expect(outline.right - line.right, closeTo(1, 0.01));
    });
  }

  testWidgets('limite acima de todo gasto define o fim da escala', (
    tester,
  ) async {
    await _pump(
      tester,
      entries: const [
        CategoryBarEntry(categoryId: 'fun', cents: 100, limitCents: 400),
      ],
    );

    final bar = tester.getRect(_bar('fun'));
    expect(_fillWidth(tester, 'fun'), closeTo(bar.width / 4, 0.1));
    expect(tester.getRect(_mark('fun')).right, closeTo(bar.right, 0.1));
  });

  testWidgets('tudo zerado não divide por zero', (tester) async {
    await _pump(
      tester,
      entries: const [CategoryBarEntry(categoryId: 'fun', cents: 0)],
    );

    expect(_fillWidth(tester, 'fun'), 0);
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets('a barra usa a cor da categoria no ${brightness.name}', (
      tester,
    ) async {
      await _pump(tester, brightness: brightness);

      expect(
        tester.widget<BudgetBar>(_bar('food')).color,
        categoryColor(30, brightness),
      );
      expect(
        tester.widget<BudgetBar>(_bar(null)).color,
        categoryColor(null, brightness),
      );
    });
  }

  testWidgets('a seleção é visível e vale para a categoria', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      selected: const CategoryBarEntry(categoryId: null, cents: 1),
    );

    BorderSide side(String? id) {
      final material = tester.widget<Material>(
        find.descendant(of: _row(id), matching: find.byType(Material)).first,
      );
      return (material.shape! as RoundedRectangleBorder).side;
    }

    expect(side(null).style, BorderStyle.solid);
    expect(side('food').style, BorderStyle.none);
    expect(
      tester.getSemantics(find.text('Sem categoria')),
      isSemantics(isSelected: true),
    );
    handle.dispose();
  });

  testWidgets('leitor de tela ouve nome, valor e limite, e consegue tocar', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final taps = <CategoryBarEntry>[];
    await _pump(tester, taps: taps);

    const label =
        'Restaurantes e Delivery, R\$ 800,00, limite R\$ 600,00, '
        'acima do limite';
    tester.semantics.tap(find.semantics.byLabel(label));
    expect(taps, [_food]);
    expect(
      find.semantics.byLabel('Lazer, R\$ 0,00, limite R\$ 400,00'),
      findsOne,
    );
    handle.dispose();
  });

  testWidgets('o modo discreto esconde valores na tela e na semântica', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, discreet: true);

    expect(find.textContaining(RegExp(r'\d,\d\d')), findsNothing);
    expect(find.semantics.byLabel(RegExp(r'\d,\d\d')), findsNothing);
    expect(
      find.semantics.byLabel('Lazer, R\$ ••••, limite R\$ ••••'),
      findsOne,
    );
    handle.dispose();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('nome e valor se leem em 320 dp a ${scale * 100}%', (
      tester,
    ) async {
      await _pump(
        tester,
        entries: const [CategoryBarEntry(categoryId: 'food', cents: 123456789)],
        width: 320,
        scale: scale,
      );

      for (final (text, start, end) in [
        ('Restaurantes e Delivery', 0, 12),
        ('R\$ 1.234.567,89', 3, 15),
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        final lines = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: start, extentOffset: end),
            )
            .map((box) => box.top.round())
            .toSet();
        expect(lines, hasLength(1), reason: text);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
