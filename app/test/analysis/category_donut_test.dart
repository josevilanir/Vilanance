import 'dart:math';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/analysis/presentation/category_donut.dart';
import 'package:vilanance/analysis/presentation/donut_painter.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/category_badge.dart';
import 'package:vilanance/theme/category_color.dart';
import 'package:vilanance/theme/tokens.dart';

import '../support/app_fonts.dart';

CategoryRow _category(String id, String name, int hue) => CategoryRow(
  id: id,
  name: name,
  icon: 'restaurant',
  colorHue: hue,
  nature: CategoryNature.expense,
  tracked: false,
  archived: false,
  createdAt: DateTime.utc(2026),
);

final _categories = {
  'food': _category('food', 'Restaurantes e Delivery', 30),
  'fun': _category('fun', 'Lazer', 200),
};

const _food = SingleCategoryShare('food', 500000);
const _fun = SingleCategoryShare('fun', 300000);
const _none = SingleCategoryShare(null, 150000);
const _rest = RestShare(['a', 'b'], 50000);
const _shares = <CategoryShare>[_food, _fun, _none, _rest];

const _ringRadius = 100.0;

Future<void> _pump(
  WidgetTester tester, {
  List<CategoryShare> shares = _shares,
  int totalCents = 990000,
  CategoryShare? selected,
  List<CategoryShare>? taps,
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
              child: CategoryDonut(
                shares: shares,
                totalCents: totalCents,
                categories: _categories,
                selected: selected,
                onSelected: (share) => taps?.add(share),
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

final _ring = find.byKey(const ValueKey('donut-ring'));

Offset _at(WidgetTester tester, double turn, [double radius = _ringRadius]) =>
    tester.getCenter(_ring) +
    Offset(sin(2 * pi * turn) * radius, -cos(2 * pi * turn) * radius);

List<String> _labels(WidgetTester tester) => [
  for (final node in find.semantics.byFlag(SemanticsFlag.isButton).evaluate())
    node.label,
];

void _expectReadable(WidgetTester tester, String text, String word) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  expect(paragraph.didExceedMaxLines, isFalse, reason: text);
  final start = text.indexOf(word);
  final lines = paragraph
      .getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + word.length),
      )
      .map((box) => box.top.round())
      .toSet();
  expect(lines, hasLength(1), reason: '"$word" partido em "$text"');
}

Finder _lineOf(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(InkWell));

Finder _inLine(String name, Finder matching) =>
    find.descendant(of: _lineOf(name), matching: matching);

Color _ringColor(WidgetTester tester, int index) {
  final paint = tester.widget<CustomPaint>(_ring);
  return (paint.painter! as DonutPainter).colors[index];
}

double _contrast(Color a, Color b) {
  final high = max(a.computeLuminance(), b.computeLuminance());
  final low = min(a.computeLuminance(), b.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

DonutPainter _painter({
  List<int> values = const [2, 1],
  List<Color> colors = const [Color(0xFF000000), Color(0xFFFFFFFF)],
  int? selected,
  Color emptyColor = const Color(0xFF111111),
}) => DonutPainter(
  values: [...values],
  colors: [...colors],
  selected: selected,
  emptyColor: emptyColor,
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('tocar em cada fatia do anel devolve a fatia certa', (
    tester,
  ) async {
    final taps = <CategoryShare>[];
    await _pump(tester, taps: taps);

    for (final turn in [0.25, 0.65, 0.87, 0.975]) {
      await tester.tapAt(_at(tester, turn));
    }

    expect(taps, _shares);
  });

  testWidgets('tocar no centro ou fora do anel não seleciona nada', (
    tester,
  ) async {
    final taps = <CategoryShare>[];
    await _pump(tester, taps: taps);

    await tester.tapAt(tester.getCenter(_ring));
    await tester.tapAt(_at(tester, 0.25, 60));
    await tester.tapAt(_at(tester, 0.125, 135));

    expect(taps, isEmpty);
  });

  testWidgets('uma categoria sozinha desenha o anel inteiro', (tester) async {
    final taps = <CategoryShare>[];
    await _pump(tester, shares: [_fun], totalCents: 300000, taps: taps);

    expect(
      _ring,
      paints
        ..arc(sweepAngle: 2 * pi, color: categoryColor(200, Brightness.light)),
    );
    for (final turn in [0.0, 0.25, 0.5, 0.75, 0.999]) {
      await tester.tapAt(_at(tester, turn));
    }
    expect(taps, List.filled(5, _fun));
  });

  testWidgets('sem fatia positiva o anel fica vazio e o total aparece', (
    tester,
  ) async {
    final taps = <CategoryShare>[];
    await _pump(tester, shares: const [], totalCents: -1000, taps: taps);

    await tester.tapAt(_at(tester, 0.25));

    expect(taps, isEmpty);
    expect(find.text('-R\$ 10,00'), findsOneWidget);
  });

  testWidgets('o centro mostra o total recebido, não a soma das fatias', (
    tester,
  ) async {
    await _pump(tester, totalCents: 912345);

    expect(find.text('R\$ 9.123,45'), findsOneWidget);
  });

  testWidgets('cada fatia tem rótulo com nome, valor e percentual', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final taps = <CategoryShare>[];
    await _pump(tester, taps: taps);

    expect(_labels(tester), [
      'Restaurantes e Delivery, R\$ 5.000,00, 50%',
      'Lazer, R\$ 3.000,00, 30%',
      'Sem categoria, R\$ 1.500,00, 15%',
      'Demais, R\$ 500,00, 5%',
    ]);
    for (final label in _labels(tester)) {
      tester.semantics.tap(find.semantics.byLabel(label));
    }
    expect(taps, _shares);
    handle.dispose();
  });

  testWidgets('fatia minúscula continua alcançável', (tester) async {
    const tiny = SingleCategoryShare('fun', 1);
    final taps = <CategoryShare>[];
    await _pump(tester, shares: [_food, tiny], taps: taps);

    final row = find.ancestor(
      of: find.text('Lazer'),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
    await tester.tap(row);
    expect(taps, [tiny]);
  });

  testWidgets('a seleção é marcada pela categoria, não pela instância', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, selected: SingleCategoryShare('fun', 1));

    expect(
      tester.getSemantics(find.text('Lazer')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Demais')),
      isSemantics(isSelected: false),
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
    expect(_labels(tester).first, 'Restaurantes e Delivery, R\$ ••••, 50%');
    handle.dispose();
  });

  testWidgets('o toque vale numa faixa de 44 dp em volta do anel', (
    tester,
  ) async {
    final taps = <CategoryShare>[];
    await _pump(tester, taps: taps);

    await tester.tapAt(_at(tester, 0.125, 76));
    await tester.tapAt(_at(tester, 0.125, 124));
    expect(taps, isEmpty);

    await tester.tapAt(_at(tester, 0.125, 80));
    await tester.tapAt(_at(tester, 0.125, 120));
    expect(taps, [_food, _food]);
  });

  testWidgets('só a fatia selecionada fica mais grossa', (tester) async {
    await _pump(tester, selected: _fun);

    expect(
      _ring,
      paints
        ..arc(strokeWidth: 32)
        ..arc(strokeWidth: 40)
        ..arc(strokeWidth: 32)
        ..arc(strokeWidth: 32),
    );
  });

  test('o anel só repinta quando muda o que ele desenha', () {
    final old = _painter();

    expect(_painter().shouldRepaint(old), isFalse);
    for (final changed in [
      _painter(values: [1, 2]),
      _painter(colors: const [Color(0xFF000000), Color(0xFF222222)]),
      _painter(selected: 0),
      _painter(emptyColor: const Color(0xFF333333)),
    ]) {
      expect(changed.shouldRepaint(old), isTrue);
    }
  });

  for (final (chosen, other, share) in [
    ('Sem categoria', 'Demais', _none as CategoryShare),
    ('Demais', 'Sem categoria', _rest as CategoryShare),
  ]) {
    testWidgets('selecionar "$chosen" não marca "$other"', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, selected: share);

      expect(
        tester.getSemantics(find.text(chosen)),
        isSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(find.text(other)),
        isSemantics(isSelected: false),
      );
      handle.dispose();
    });
  }

  testWidgets('a legenda distingue "Demais" e "Sem categoria" pela forma', (
    tester,
  ) async {
    await _pump(tester);

    expect(_inLine('Lazer', find.byType(CategoryBadge)), findsOne);
    expect(_inLine('Demais', find.byType(CategoryBadge)), findsNothing);
    expect(_inLine('Sem categoria', find.byType(CategoryBadge)), findsNothing);
    expect(_inLine('Demais', find.byIcon(Icons.workspaces_rounded)), findsOne);
    expect(
      _inLine('Sem categoria', find.byIcon(Icons.circle_outlined)),
      findsOne,
    );
    expect(
      _inLine('Sem categoria', find.byIcon(Icons.workspaces_rounded)),
      findsNothing,
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets('"Demais" e "Sem categoria" se distinguem pela luz no '
        '${brightness.name}', (tester) async {
      await _pump(tester, brightness: brightness);

      expect(
        _contrast(_ringColor(tester, 2), _ringColor(tester, 3)),
        greaterThanOrEqualTo(2),
      );
    });
  }

  testWidgets('o total que cabe fica no centro do anel', (tester) async {
    await _pump(tester, totalCents: 990000);

    final total = find.text('R\$ 9.900,00');
    expect(
      tester.getCenter(total).dy,
      closeTo(tester.getCenter(_ring).dy, 0.5),
    );
  });

  testWidgets('a 200% o total que não cabe sai do anel em tamanho natural', (
    tester,
  ) async {
    final total = find.text('R\$ 9.900,00');
    await _pump(tester, width: 320);
    final normal = tester.getRect(total);

    await _pump(tester, width: 320, scale: 2);
    final large = tester.getRect(total);

    expect(large.height, closeTo(normal.height * 2, 2));
    expect(large.width, closeTo(normal.width * 2, 4));
    expect(large.bottom, lessThanOrEqualTo(tester.getRect(_ring).top));
  });

  for (final brightness in Brightness.values) {
    testWidgets('cores das fatias no tema ${brightness.name}', (tester) async {
      await _pump(tester, brightness: brightness);
      final colors = brightness == Brightness.dark
          ? VColors.dark
          : VColors.light;

      expect(
        _ring,
        paints
          ..arc(color: categoryColor(30, brightness))
          ..arc(color: categoryColor(200, brightness))
          ..arc(color: categoryColor(null, brightness))
          ..arc(color: Color.lerp(colors.textVariant, colors.text, 0.5)),
      );
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('nome e valor se leem em 320 dp a ${scale * 100}%', (
      tester,
    ) async {
      await _pump(
        tester,
        shares: const [SingleCategoryShare('food', 123456789)],
        totalCents: 123456789,
        width: 320,
        scale: scale,
      );

      _expectReadable(tester, 'Restaurantes e Delivery', 'Restaurantes');
      final values = find.text('R\$ 1.234.567,89');
      expect(values, findsNWidgets(2));
      for (final element in values.evaluate()) {
        final paragraph = element.renderObject! as RenderParagraph;
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          paragraph
              .getBoxesForSelection(
                const TextSelection(baseOffset: 3, extentOffset: 15),
              )
              .map((box) => box.top.round())
              .toSet(),
          hasLength(1),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
