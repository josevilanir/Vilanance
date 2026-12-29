import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/investments/presentation/balance_line_painter.dart';
import 'package:vilanance/investments/presentation/carousel_dots.dart';
import 'package:vilanance/investments/presentation/investment_entries.dart';
import 'package:vilanance/investments/presentation/investment_timeline.dart';
import 'package:vilanance/investments/presentation/saved_totals.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/presentation/detail/detail_screen.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';

String _fixed(String text) => text.replaceAll(r'R$ ', 'R\$\u00A0');

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String bank;
  var sequence = 0;

  setUp(() async {
    db = openTestDatabase();
    bank = await AccountsRepository(db).create(
      name: 'Nubank',
      institution: Institution.nubank,
      kind: AccountKind.checking,
      now: DateTime.utc(2026),
    );
  });

  Future<void> move(
    int cents, {
    int year = 2026,
    int month = 10,
    bool withdrawal = false,
    String? description,
    RecordStatus status = RecordStatus.confirmed,
    ReconciliationStatus reconciliation = ReconciliationStatus.none,
  }) => insertManualEntry(
    db,
    id: 'm${++sequence}',
    accountId: bank,
    cents: cents,
    date: DateTime.utc(year, month, 5),
    description: description,
    categoryId: withdrawal
        ? investmentWithdrawalCategoryId
        : investmentCategoryId,
    income: withdrawal,
    status: status,
    reconciliation: reconciliation,
  );

  Future<void> open(
    WidgetTester tester, {
    double width = 412,
    double scale = 1,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, db);
    tester.view.physicalSize = Size(width * 3, 6000 * 3);
    await settle(tester);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.tap(find.text('Investimentos'));
    await settle(tester);
  }

  Future<void> goTo(WidgetTester tester, String page) async {
    await tester.tap(
      find.byWidgetPredicate((w) => w is CarouselDot && w.name == page),
    );
    await settle(tester);
  }

  Iterable<BalanceLinePainter> lines(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<BalanceLinePainter>();

  Finder inside(Type type, String text) =>
      find.descendant(of: find.byType(type), matching: find.text(_fixed(text)));

  testWidgets('R15.4 guardado no mês e acumulado batem com os lançamentos', (
    tester,
  ) async {
    await move(50000);
    await move(20000, withdrawal: true);
    await move(100000, month: 3);
    await move(70000, year: 2024, month: 1);
    await move(11111, status: RecordStatus.staging);
    await move(22222, reconciliation: ReconciliationStatus.reconciled);
    await open(tester);
    await goTo(tester, 'Resumo');

    expect(inside(SavedTotals, r'R$ 300,00'), findsOneWidget);
    expect(inside(SavedTotals, r'R$ 2.000,00'), findsOneWidget);
    await goTo(tester, 'Lançamentos');
    expect(inside(InvestmentEntries, r'R$ 500,00'), findsOneWidget);
    expect(inside(InvestmentEntries, r'R$ 200,00'), findsOneWidget);
    expect(find.byType(InvestmentEntryTile), findsNWidgets(2));

    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);
    expect(find.text('Nenhum aporte ou resgate em setembro.'), findsOneWidget);
    await goTo(tester, 'Resumo');
    expect(inside(SavedTotals, r'R$ 0,00'), findsOneWidget);
    expect(inside(SavedTotals, r'R$ 1.700,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R15.4 guardado negativo aparece com o sinal', (tester) async {
    await move(20000, withdrawal: true);
    await open(tester);
    await goTo(tester, 'Resumo');

    expect(inside(SavedTotals, r'-R$ 200,00'), findsNWidgets(2));
    await unmountApp(tester);
  });

  testWidgets('T14 a evolução lista só os meses com movimento', (tester) async {
    await move(40000);
    await move(10000, withdrawal: true);
    await move(20000, year: 2025, month: 11);
    await move(99900, year: 2025);
    await open(tester);
    await goTo(tester, 'Evolução');

    expect(find.byType(TimelineRow), findsNWidgets(2));
    expect(inside(InvestmentTimeline, 'Outubro 2026'), findsOneWidget);
    expect(inside(InvestmentTimeline, 'Novembro 2025'), findsOneWidget);
    expect(inside(InvestmentTimeline, 'Setembro 2026'), findsNothing);
    expect(inside(InvestmentTimeline, 'Outubro 2025'), findsNothing);
    expect(inside(InvestmentTimeline, r'Aplicou R$ 400,00'), findsOneWidget);
    expect(inside(InvestmentTimeline, r'Resgatou R$ 100,00'), findsOneWidget);
    expect(find.textContaining('Sem movimento'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Outubro 2026')).dy,
      lessThan(tester.getTopLeft(find.text('Novembro 2025')).dy),
    );
    await unmountApp(tester);
  });

  testWidgets('R15.4 a linha traz o guardado acumulado mês a mês', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await move(99900, year: 2025);
    await move(20000, year: 2025, month: 11);
    await move(40000);
    await move(10000, withdrawal: true);
    await open(tester);
    await goTo(tester, 'Evolução');

    expect(lines(tester).single.balances, [
      for (var i = 0; i < 11; i++) 119900,
      149900,
    ]);
    expect(
      find.bySemanticsLabel(
        _fixed(
          r'Guardado acumulado: R$ 1.199,00 em Novembro 2025, '
          r'R$ 1.499,00 em Outubro 2026',
        ),
      ),
      findsOneWidget,
    );
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('T14 a evolução termina no mês mostrado', (tester) async {
    await move(40000);
    await move(10000, month: 9);
    await move(20000, year: 2025);
    await open(tester);
    await goTo(tester, 'Evolução');

    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);

    expect(inside(InvestmentTimeline, '12 meses até setembro'), findsOneWidget);
    expect(inside(InvestmentTimeline, 'Outubro 2026'), findsNothing);
    expect(inside(InvestmentTimeline, 'Outubro 2025'), findsOneWidget);
    expect(inside(InvestmentTimeline, r'Aplicou R$ 200,00'), findsOneWidget);
    expect(lines(tester).single.balances.last, 30000);
    await unmountApp(tester);
  });

  testWidgets('T14 12 meses parados são ditos em texto', (tester) async {
    await move(40000, year: 2024);
    await open(tester);
    await goTo(tester, 'Evolução');

    expect(find.byType(TimelineRow), findsNothing);
    expect(find.text('Sem movimento nos últimos 12 meses'), findsOneWidget);
    expect(lines(tester).single.balances, List.filled(12, 40000));
    await unmountApp(tester);
  });

  test('R15.4 a linha cabe no quadro, inclusive parada e negativa', () {
    const size = Size(200, 100);
    List<Offset> points(List<int> balances) => BalanceLinePainter(
      balances: balances,
      color: Colors.green,
      baselineColor: Colors.grey,
    ).pointsFor(size);

    final rising = points([-100, 0, 300]);
    expect(rising.first.dx, lessThan(rising.last.dx));
    expect(rising.first.dy, greaterThan(rising[1].dy));
    expect(rising[1].dy, greaterThan(rising.last.dy));
    for (final list in [
      rising,
      points([0, 0]),
      points([500, 500]),
      points([-500, -100]),
    ]) {
      for (final point in list) {
        expect(point.dx, inInclusiveRange(0, size.width));
        expect(point.dy, inInclusiveRange(0, size.height));
      }
    }
  });

  testWidgets('R15.1 o começo cita o nome atual da categoria do app', (
    tester,
  ) async {
    await CategoriesRepository(db).update(
      investmentCategoryId,
      const CategoriesCompanion(name: Value('Caixinhas')),
    );
    await open(tester);

    expect(find.textContaining('na categoria "Caixinhas"'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T14 tocar num lançamento abre o detalhe', (tester) async {
    final semantics = tester.ensureSemantics();
    await move(50000, description: 'Tesouro Selic');
    await open(tester);
    await goTo(tester, 'Lançamentos');

    expect(
      tester.getSemantics(find.byType(InvestmentEntryTile)),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tester.tap(find.text('Tesouro Selic'));
    await settle(tester);

    expect(find.byType(DetailScreen), findsOneWidget);
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R15.4 o aviso sobre o rendimento está na tela', (tester) async {
    await move(50000);
    await open(tester);
    await goTo(tester, 'Resumo');

    expect(find.textContaining('não vê o rendimento'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T14 sem movimento a tela explica como começar', (tester) async {
    await open(tester);

    expect(find.textContaining('Nada guardado ainda.'), findsOneWidget);
    expect(find.byType(SavedTotals), findsNothing);
    expect(find.byType(InvestmentTimeline), findsNothing);
    expect(find.byType(InvestmentEntries), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R13.5 o modo discreto esconde guardado, linha e lançamentos', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await move(12345);
    await move(23456, withdrawal: true);
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await open(tester);

    void hidden() {
      for (final digits in ['123,45', '234,56', '111,11']) {
        expect(find.textContaining(digits), findsNothing);
        expect(find.bySemanticsLabel(RegExp(digits)), findsNothing);
      }
      expect(find.textContaining('-R'), findsNothing);
      expect(lines(tester), isEmpty);
    }

    await goTo(tester, 'Resumo');
    hidden();
    expect(inside(SavedTotals, r'R$ ••••'), findsNWidgets(2));
    await goTo(tester, 'Evolução');
    hidden();
    expect(inside(InvestmentTimeline, r'Aplicou R$ ••••'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Guardado acumulado')), findsNothing);
    expect(find.text('Guardado acumulado (estimado)'), findsNothing);
    await goTo(tester, 'Lançamentos');
    hidden();
    expect(inside(InvestmentEntries, r'R$ ••••'), findsNWidgets(2));
    semantics.dispose();
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T14 em 320 dp a ${(scale * 100).round()}% o guardado, a '
        'evolução e os lançamentos se leem', (tester) async {
      const name = 'Aplicação RDB Nu Financeira';
      await move(1234567, description: name);
      await move(12345678, year: 2024);
      await move(234567, month: 9, withdrawal: true);
      await open(tester, width: 320, scale: scale);
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      await settle(tester);

      void reads(Type type, String text) =>
          expectWholeWords(tester, inside(type, text), _fixed(text));
      await goTo(tester, 'Resumo');
      reads(SavedTotals, r'R$ 12.345,67');
      reads(SavedTotals, r'R$ 133.456,78');
      final total = inside(SavedTotals, r'R$ 133.456,78');
      expect(
        tester.getRect(total).height / tester.getSize(total).height,
        greaterThan(0.8),
      );
      final note = find.textContaining('não vê o rendimento');
      expectWholeWords(tester, note, tester.widget<Text>(note).data!);
      await goTo(tester, 'Evolução');
      reads(InvestmentTimeline, '12 meses até outubro');
      reads(InvestmentTimeline, 'Guardado acumulado (estimado)');
      reads(InvestmentTimeline, r'Aplicou R$ 12.345,67');
      reads(InvestmentTimeline, r'Resgatou R$ 2.345,67');
      reads(InvestmentTimeline, 'Setembro 2026');
      await goTo(tester, 'Lançamentos');
      reads(InvestmentEntries, 'Lançamentos do mês');
      reads(InvestmentEntries, name);
      reads(InvestmentEntries, r'R$ 12.345,67');
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }
}
