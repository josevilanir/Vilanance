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

void main() {
  setUpAll(initDateFormats);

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
}
