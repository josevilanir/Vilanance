import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/home/application/home_providers.dart';
import 'package:vilanance/home/presentation/month_summary_section.dart';
import 'package:vilanance/home/presentation/pace_chart.dart';
import 'package:vilanance/home/presentation/pace_painter.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/tokens.dart';

import '../support/app_fonts.dart';
import '../support/text_layout.dart';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  final october = YearMonth(2026, 10);

  Pace pace({
    List<int> curve = const [100, 300],
    List<int> previous = const [],
    int? projected,
    int? today = 2,
  }) => (
    curve: curve,
    previousCurve: previous,
    projectedCents: projected,
    todayDay: today,
  );

  LedgerEntry entry(int cents, TransactionType type) => LedgerEntry(
    id: type.name,
    accountId: 'nu',
    competence: october,
    purchaseDate: october.firstDay,
    amountCents: cents,
    type: type,
    origin: TransactionOrigin.imported,
    recordStatus: RecordStatus.confirmed,
  );

  HomeData data(
    YearMonth month,
    Pace pace, {
    List<LedgerEntry> entries = const [],
    MonthCompleteness? completeness,
    int? changePercent,
  }) => HomeData(
    month: month,
    summary: summarizeMonth(month, entries),
    tracked: trackedOverview(
      month,
      entries: const [],
      trackedCategoryIds: const [],
      budgets: const [],
      referenceIncomeCents: null,
    ),
    completeness:
        completeness ??
        monthCompleteness(
          month,
          accounts: const [],
          today: DateTime.utc(2026, 10, 19),
        ),
    changePercent: changePercent,
    categories: const {},
    accounts: const {},
    pace: pace,
  );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double width = 320,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          builder: (context, app) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: app!,
          ),
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }

  Widget chart(Pace pace, {YearMonth? month, bool showPrevious = false}) =>
      PaceChart(
        month: month ?? october,
        pace: pace,
        showPrevious: showPrevious,
        discreet: false,
      );

  PaceGeometry geometryOf(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<PacePainter>()
      .single
      .geometry;

  void expectDrawable(WidgetTester tester) {
    final geometry = geometryOf(tester);
    for (final point in [
      ...geometry.curve,
      ...geometry.previous,
      ?geometry.projection,
    ]) {
      expect(point.isFinite, isTrue);
      expect(point.dy, inInclusiveRange(geometry.top, 98));
    }
    expect(tester.takeException(), isNull);
  }

  for (final (name, degenerate) in [
    ('um dia só', pace(curve: [500], today: 1)),
    ('tudo zero', pace(curve: [0, 0, 0], previous: [0, 0], today: 3)),
    ('curva negativa', pace(curve: [-500, -900], previous: [-10])),
    ('curva vazia', pace(curve: [], today: null)),
  ]) {
    testWidgets('gráfico desenha com $name', (tester) async {
      await pump(tester, chart(degenerate, showPrevious: true));
      expectDrawable(tester);
      await tester.drag(find.byType(PaceChart), const Offset(60, 0));
      await tester.pump();
      expectDrawable(tester);
    });
  }

  testWidgets('mês de 30 dias fecha a curva anterior com o dia 31 dela', (
    tester,
  ) async {
    final previous = [for (var day = 1; day <= 31; day++) day * 100];
    await pump(
      tester,
      chart(
        pace(curve: [3100], previous: previous, today: 1),
        month: YearMonth(2026, 11),
        showPrevious: true,
      ),
    );

    final geometry = geometryOf(tester);
    expect(geometry.previous, hasLength(30));
    expect(geometry.previous.last.dx, 320);
    expect(geometry.previous.last.dy, geometry.curve.single.dy);
  });

  testWidgets('a curva anterior só entra na escala com o chip ligado', (
    tester,
  ) async {
    final both = pace(previous: [900000]);
    await pump(tester, chart(both));
    expect(geometryOf(tester).previous, isEmpty);
    expect(geometryOf(tester).curve.last.dy, geometryOf(tester).top);

    await pump(tester, chart(both, showPrevious: true));
    expect(geometryOf(tester).curve.last.dy, greaterThan(90));
  });

  testWidgets('a projeção termina no último dia; mês passado não a desenha', (
    tester,
  ) async {
    await pump(tester, chart(pace(projected: 600)));
    expect(geometryOf(tester).projection!.dx, 320);
    expect(geometryOf(tester).projection!.dy, geometryOf(tester).top);

    await pump(tester, chart(pace(projected: 600, today: null)));
    expect(geometryOf(tester).projection, isNull);
  });

  for (final (day, edge) in [(1, 'esquerda'), (31, 'direita')]) {
    testWidgets('rótulo de hoje fica inteiro na borda $edge', (tester) async {
      await pump(
        tester,
        chart(pace(curve: List.filled(day, 100), today: day)),
        textScale: 2,
      );
      final label = tester.getRect(find.text('hoje, dia $day'));
      final bounds = tester.getRect(find.byType(PaceChart));
      expect(label.left, greaterThanOrEqualTo(bounds.left));
      expect(label.right, lessThanOrEqualTo(bounds.right));
      expect(label.top, greaterThanOrEqualTo(bounds.top));
    });
  }

  testWidgets('hero cabe em 320 dp com fonte em 200%', (tester) async {
    const huge = 123456789;
    await pump(
      tester,
      MonthSummarySection(
        data: data(
          october,
          pace(curve: [0, huge], previous: [huge], projected: huge),
          entries: [
            entry(-huge, TransactionType.purchase),
            entry(huge * 2, TransactionType.income),
          ],
          completeness: MonthCompleteness(MonthStatus.partial, [
            MissingCoverage('nu', october.firstDay, october.lastDay),
          ], accountCount: 1),
          changePercent: 1234,
        ),
        discreet: false,
      ),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    final chip = tester.getRect(find.text('vs mês anterior'));
    expect(chip.right, inInclusiveRange(255, 280));
    expect(find.textContaining('Falta'), findsNothing);
    expect(find.text('Receber'), findsNothing);
    await tester.tap(find.text('vs mês anterior'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('chip tem alvo de toque de 44 e mês completo diz completo', (
    tester,
  ) async {
    await pump(
      tester,
      MonthSummarySection(
        data: data(
          october,
          pace(previous: [200]),
          completeness: const MonthCompleteness(
            MonthStatus.complete,
            [],
            accountCount: 1,
          ),
        ),
        discreet: false,
      ),
    );

    final target = find.ancestor(
      of: find.text('vs mês anterior'),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
    expect(find.text('Gastos em outubro · completo'), findsOneWidget);
  });

  testWidgets('R13.5 saldo negativo só fica vermelho com o valor à mostra', (
    tester,
  ) async {
    Widget hero({required bool discreet}) => MonthSummarySection(
      data: data(
        october,
        pace(),
        entries: [entry(-5000, TransactionType.purchase)],
      ),
      discreet: discreet,
    );
    Color? balanceColor(String value) =>
        tester.widget<Text>(find.text(value).last).style!.color;

    await pump(tester, hero(discreet: false));
    expect(balanceColor(r'-R$ 50,00'), VColors.light.danger);

    await pump(tester, hero(discreet: true));
    expect(balanceColor(r'R$ ••••'), VColors.light.text);
  });

  testWidgets('o chip não passa de um mês para outro', (tester) async {
    Widget hero(YearMonth month) => MonthSummarySection(
      data: data(month, pace(previous: [200])),
      discreet: false,
    );

    await pump(tester, hero(october));
    await tester.tap(find.text('vs mês anterior'));
    await tester.pump();
    expect(geometryOf(tester).previous, isNotEmpty);

    await pump(tester, hero(YearMonth(2026, 9)));
    expect(geometryOf(tester).previous, isEmpty);
  });

  PacePainter painterOf(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<PacePainter>()
      .single;

  testWidgets('R20.7 a curva anterior usa a cor própria e termina num ponto', (
    tester,
  ) async {
    await pump(tester, chart(pace(previous: [200, 400]), showPrevious: true));

    final painter = painterOf(tester);
    final end = painter.geometry.previous.last;
    expect(
      (Canvas canvas) => painter.paint(canvas, const Size(320, 104)),
      paints
        ..path(color: VColors.light.comparison, strokeWidth: 2.5)
        ..circle(x: end.dx, y: end.dy, color: VColors.light.comparison)
        ..path(color: VColors.light.primary.withValues(alpha: 0.16))
        ..path(color: VColors.light.primary, strokeWidth: 3.5),
    );
  });

  Widget compared({
    List<int> curve = const [100, 300],
    List<int> previous = const [50, 12300],
    bool discreet = false,
  }) => MonthSummarySection(
    data: data(october, pace(curve: curve, previous: previous)),
    discreet: discreet,
  );

  final legend = find.byKey(const Key('pace-legend'));
  final phrase = find.byKey(const Key('pace-difference'));
  final previousChip = find.text('vs mês anterior');

  for (final (name, previous, expected) in [
    (
      'a menos',
      [50, 12300],
      'R\$\u00a0120,00 a menos que em setembro até o dia 2',
    ),
    ('a mais', [50, 100], 'R\$\u00a02,00 a mais que em setembro até o dia 2'),
    ('igual', [50, 300], 'Igual a setembro até o dia 2'),
    ('mês curto', [50], 'R\$\u00a00,50 a mais que em setembro até o dia 1'),
  ]) {
    testWidgets('R20.7 $name: legenda e frase só com o chip ligado', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, compared(previous: previous));
      expect(legend, findsNothing);
      expect(phrase, findsNothing);

      await tester.tap(previousChip);
      await tester.pump();
      expect(
        find.descendant(of: legend, matching: find.text('outubro')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: legend, matching: find.text('setembro')),
        findsOneWidget,
      );
      expect(tester.widget<Text>(phrase).data, expected);
      expect(
        find.bySemanticsLabel(RegExp(RegExp.escape(expected))),
        findsOneWidget,
      );

      await tester.tap(previousChip);
      await tester.pump();
      expect(legend, findsNothing);
      expect(phrase, findsNothing);
      semantics.dispose();
    });
  }

  testWidgets('R13.5 R20.7 no modo discreto a frase some, também no leitor de '
      'tela', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, compared(discreet: true));
    await tester.tap(previousChip);
    await tester.pump();

    expect(legend, findsOneWidget);
    expect(phrase, findsNothing);
    expect(find.bySemanticsLabel(RegExp('a menos|a mais|Igual')), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'\d,\d{2}')), findsNothing);
    semantics.dispose();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('R20.7 legenda e frase se leem em 320 dp a ${scale}x', (
      tester,
    ) async {
      await pump(tester, compared(), textScale: scale);
      await tester.tap(previousChip);
      await tester.pump();

      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(phrase).data!;
      expectWholeWords(tester, phrase, text);
      for (final name in ['outubro', 'setembro']) {
        expectWholeWords(
          tester,
          find.descendant(of: legend, matching: find.text(name)),
          name,
        );
      }
    });
  }
}
