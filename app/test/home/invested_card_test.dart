import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/home/presentation/invested_card.dart';
import 'package:vilanance/home/presentation/month_totals.dart';
import 'package:vilanance/investments/application/investments_providers.dart';
import 'package:vilanance/investments/presentation/goal_ring.dart';
import 'package:vilanance/investments/presentation/investments_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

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

  Future<String> entry(
    int cents, {
    int month = 10,
    bool income = false,
    String? categoryId,
  }) async {
    final id = 'e${++sequence}';
    await insertManualEntry(
      db,
      id: id,
      accountId: bank,
      cents: cents,
      date: DateTime.utc(2026, month, 5),
      income: income,
      categoryId: categoryId,
    );
    return id;
  }

  Future<void> invest(int cents, {int month = 10}) =>
      entry(cents, month: month, categoryId: investmentCategoryId);

  Future<void> withdraw(int cents) =>
      entry(cents, income: true, categoryId: investmentWithdrawalCategoryId);

  Future<void> settings(AppSettingsCompanion changes) =>
      SettingsRepository(db).update(changes);

  Future<void> goal(int cents) =>
      settings(AppSettingsCompanion(investmentGoalCents: Value(cents)));

  Future<void> open(
    WidgetTester tester, {
    double width = 412,
    double scale = 1,
    List<Override> overrides = const [],
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, db, overrides: overrides);
    tester.view.physicalSize = Size(width * 3, 3000 * 3);
    await settle(tester);
  }

  Finder inTotals(String text) =>
      find.descendant(of: find.byType(MonthTotals), matching: find.text(text));

  Finder inCard(String text) => find.descendant(
    of: find.byType(InvestedCard),
    matching: find.text(_fixed(text)),
  );

  final button = find.byKey(const Key('home-invested'));

  double top(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  testWidgets('R2.3 o Livre no mês desconta gastos e investido líquido', (
    tester,
  ) async {
    await entry(500000, income: true);
    await entry(120000);
    await invest(80000);
    await withdraw(30000);
    await open(tester);

    expect(inTotals(r'+R$ 5.000,00'), findsOneWidget);
    expect(inTotals('Investido'), findsOneWidget);
    expect(inTotals(r'R$ 500,00'), findsOneWidget);
    expect(inTotals('Livre no mês'), findsOneWidget);
    expect(inTotals(r'R$ 3.300,00'), findsOneWidget);
    expect(find.text('Saldo'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 sem aporte nem resgate o Investido não aparece', (
    tester,
  ) async {
    await entry(500000, income: true);
    await entry(120000);
    await open(tester);

    expect(inTotals('Investido'), findsNothing);
    expect(inTotals(r'R$ 3.800,00'), findsOneWidget);
    expect(button, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 aporte e resgate iguais ainda mostram o Investido', (
    tester,
  ) async {
    await invest(30000);
    await withdraw(30000);
    await open(tester);

    expect(inTotals('Investido'), findsOneWidget);
    expect(find.text('Lance seu primeiro gasto'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 mês só com aporte não aparece como vazio', (tester) async {
    await invest(80000);
    await open(tester);

    expect(find.text('Lance seu primeiro gasto'), findsNothing);
    expect(inTotals(r'R$ 800,00'), findsOneWidget);
    expect(inTotals(r'-R$ 800,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 o card traz o anel e o líquido, fica entre Acompanhados e '
      'A receber e abre a T14', (tester) async {
    final semantics = tester.ensureSemantics();
    final people = PeopleRepository(db);
    final ana = await people.create(name: 'Ana', now: DateTime.utc(2026));
    final shared = await entry(5000);
    await people.replaceShares(shared, [PersonShare(ana, -5000)]);
    await goal(100000);
    await invest(40000);
    await withdraw(10000);
    await open(tester);

    expect(tester.widget<GoalRing>(find.byType(GoalRing)).progress, 0.3);
    expect(inCard(r'R$ 300,00 de R$ 1.000,00'), findsOneWidget);
    expect(
      top(tester, button),
      greaterThan(top(tester, find.text('Gerenciar'))),
    );
    expect(top(tester, button), lessThan(top(tester, find.text('A receber'))));
    expect(
      tester.getSemantics(button),
      isSemantics(isButton: true, hasTapAction: true),
    );

    await tester.tap(button);
    await settle(tester);
    expect(find.byType(InvestmentsScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(button, findsOneWidget);
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('T02 só com meta o card existe, mesmo em mês vazio', (
    tester,
  ) async {
    await goal(100000);
    await open(tester);

    expect(find.text('Lance seu primeiro gasto'), findsOneWidget);
    expect(inCard(r'R$ 0,00 de R$ 1.000,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 investimento de outro mês mantém o card, sem anel', (
    tester,
  ) async {
    await invest(80000, month: 7);
    await open(tester);

    expect(inCard(r'R$ 0,00 em outubro'), findsOneWidget);
    expect(find.byType(GoalRing), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 mais resgate do que aporte diz o mês, não a meta', (
    tester,
  ) async {
    await goal(100000);
    await withdraw(30000);
    await open(tester);

    expect(inCard(r'-R$ 300,00 em outubro'), findsOneWidget);
    expect(tester.widget<GoalRing>(find.byType(GoalRing)).progress, 0);
    await unmountApp(tester);
  });

  testWidgets('R11.6 só com investimento conciliado o card não existe', (
    tester,
  ) async {
    await insertManualEntry(
      db,
      id: 'conciliado',
      accountId: bank,
      cents: 5000,
      date: DateTime.utc(2026, 10, 5),
      categoryId: investmentCategoryId,
      reconciliation: ReconciliationStatus.reconciled,
    );
    await open(tester);

    expect(button, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 o primeiro aporte do mês anima o Livre a partir do valor '
      'anterior', (tester) async {
    await entry(500000, income: true);
    await open(tester);
    final before = tester.state(
      find.descendant(
        of: find.byKey(const Key('home-income')),
        matching: find.byType(TweenAnimationBuilder<int>),
      ),
    );

    await invest(80000);
    await settle(tester);

    expect(inTotals('Investido'), findsOneWidget);
    expect(before.mounted, isTrue);
    await unmountApp(tester);
  });

  testWidgets('T02 trocar o mês muda o líquido do card', (tester) async {
    await invest(80000, month: 9);
    await invest(20000);
    await open(tester);
    expect(inCard(r'R$ 200,00 em outubro'), findsOneWidget);

    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);

    expect(inCard(r'R$ 800,00 em setembro'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R13.5 o modo discreto esconde o Investido, o Livre e o card', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await goal(100000);
    await invest(100000);
    await settings(const AppSettingsCompanion(discreetMode: Value(true)));
    await open(tester);

    expect(tester.widget<GoalRing>(find.byType(GoalRing)).progress, isNull);
    expect(inCard(r'R$ •••• de R$ ••••'), findsOneWidget);
    expect(inTotals('Investido'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d,\d{2}|-R')), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'\d,\d{2}|-R')), findsNothing);
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('T02 falha ao ler os investimentos é dita no card', (
    tester,
  ) async {
    await entry(5000);
    await open(
      tester,
      overrides: [
        investmentLedgerProvider.overrideWith(
          (ref) => Stream.error(StateError('falha')),
        ),
      ],
    );

    expect(find.text('Não consegui ler os investimentos.'), findsOneWidget);
    expect(find.text('Por categoria'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 rolar até o fim e voltar não faz o card recarregar', (
    tester,
  ) async {
    await goal(100000);
    await invest(40000);
    await entry(5000);
    await open(tester, width: 320, scale: 2);
    tester.view.physicalSize = const Size(320 * 3, 400 * 3);
    await settle(tester);
    final scrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    final position = tester.state<ScrollableState>(scrollable).position;
    await tester.scrollUntilVisible(button, 100, scrollable: scrollable);
    await settle(tester);
    final atCard = position.pixels;
    position.jumpTo(0);
    await settle(tester);
    expect(find.byType(InvestedCard, skipOffstage: false), findsNothing);

    position.jumpTo(atCard);
    await tester.pump();

    expect(button, findsOneWidget);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T02 em 320 dp a ${(scale * 100).round()}% totais e card se '
        'leem', (tester) async {
      await goal(12345678);
      await entry(987654, income: true);
      await invest(234567);
      await open(tester, width: 320, scale: scale);

      for (final label in ['Livre no mês', 'Investido']) {
        expectWholeWords(tester, inTotals(label), label);
      }
      for (final value in [r'R$ 2.345,67', r'R$ 7.530,87']) {
        expectWholeWords(tester, inTotals(value), value, inOneLine: [value]);
        final shown = tester.getRect(inTotals(value)).height;
        final laidOut = tester.getSize(inTotals(value)).height;
        expect(shown / laidOut, greaterThan(0.95), reason: value);
      }
      final values = _fixed(r'R$ 2.345,67 de R$ 123.456,78');
      expectWholeWords(
        tester,
        find.text(values),
        values,
        inOneLine: [_fixed(r'R$ 2.345,67'), _fixed(r'R$ 123.456,78')],
      );
      expectWholeWords(tester, inCard('Investimentos'), 'Investimentos');
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }
}
