import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/months/presentation/month_selector.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String card;

  Future<void> spend(String description, int month) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: description,
          accountId: card,
          origin: TransactionOrigin.manual,
          purchaseDate: DateTime.utc(2026, month, 10),
          competence: YearMonth(2026, month),
          cleanDescription: description,
          amountCents: -5000,
          type: TransactionType.purchase,
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.awaiting),
          createdAt: testToday,
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    await spend('Pizza', 10);
    await spend('Feira', 9);
    await spend('Cinema', 8);
  });

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> openStatement(WidgetTester tester) =>
      tapAndSettle(tester, find.text('Extrato').last);

  Future<void> openHome(WidgetTester tester) =>
      tapAndSettle(tester, find.text('Início'));

  Future<void> drag(WidgetTester tester, double dx) async {
    await tester.timedDrag(
      find.byType(MonthSelector),
      Offset(dx, 0),
      const Duration(milliseconds: 300),
    );
    await settle(tester);
  }

  Finder shownMonth(String label) => find.descendant(
    of: find.byType(MonthSelector),
    matching: find.text(label),
  );

  testWidgets('o mês é um só: ida e volta entre Início e Extrato', (
    tester,
  ) async {
    await pumpApp(tester, db);
    await openStatement(tester);
    expect(shownMonth('Outubro'), findsOneWidget);
    await openHome(tester);

    await tapAndSettle(tester, find.byTooltip('Mês anterior'));
    await openStatement(tester);
    expect(tester.takeException(), isNull);
    expect(shownMonth('Setembro'), findsOneWidget);
    expect(find.text('Feira'), findsOneWidget);
    expect(find.text('Pizza'), findsNothing);

    await tapAndSettle(tester, find.byTooltip('Mês anterior'));
    expect(find.text('Cinema'), findsOneWidget);
    await openHome(tester);
    expect(tester.takeException(), isNull);
    expect(shownMonth('Agosto'), findsOneWidget);
    expect(find.text('Gastos em agosto · parcial'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Próximo mês'));
    await openStatement(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Feira'), findsOneWidget);
    await unmountApp(tester);
  });

  for (final (screen, open) in [
    ('Início', openHome),
    ('Extrato', openStatement),
  ]) {
    testWidgets('$screen: arrastar troca um mês por gesto, até o corrente', (
      tester,
    ) async {
      await pumpApp(tester, db);
      await open(tester);

      await drag(tester, -300);
      expect(shownMonth('Outubro'), findsOneWidget);
      await drag(tester, 20);
      expect(shownMonth('Outubro'), findsOneWidget, reason: 'arrasto curto');
      await drag(tester, 390);
      expect(shownMonth('Setembro'), findsOneWidget);
      await drag(tester, 80);
      expect(shownMonth('Agosto'), findsOneWidget);
      await drag(tester, -80);
      expect(shownMonth('Setembro'), findsOneWidget);
      await unmountApp(tester);
    });
  }

  testWidgets('leitor de tela troca o mês por ação de ajuste', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, db);

    tester.semantics.decrease(find.semantics.byValue('Outubro 2026'));
    await settle(tester);
    expect(shownMonth('Setembro'), findsOneWidget);
    tester.semantics.increase(find.semantics.byValue('Setembro 2026'));
    await settle(tester);
    expect(shownMonth('Outubro'), findsOneWidget);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Mês'))
          .getSemanticsData()
          .hasAction(SemanticsAction.increase),
      isFalse,
    );
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('trocar o mês em outra tela limpa a seleção do Extrato', (
    tester,
  ) async {
    await pumpApp(tester, db);
    await openStatement(tester);
    await tester.longPress(find.text('Pizza'));
    await settle(tester);
    expect(find.text('1 selecionado'), findsOneWidget);

    await openHome(tester);
    await tapAndSettle(tester, find.byTooltip('Mês anterior'));
    await openStatement(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('1 selecionado'), findsNothing);
    expect(shownMonth('Setembro'), findsOneWidget);

    await openHome(tester);
    await tapAndSettle(tester, find.byTooltip('Próximo mês'));
    await openStatement(tester);
    expect(find.text('1 selecionado'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('entrar em seleção não move a lista em tela estreita', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, db);
    tester.view.physicalSize = const Size(360 * 3, 915 * 3);
    await settle(tester);
    await openStatement(tester);
    final list = find.byKey(ValueKey(YearMonth(2026, 10)));
    final before = tester.getRect(list);
    await tester.longPress(find.text('Pizza'));
    await settle(tester);

    expect(find.byTooltip('Cancelar seleção'), findsOneWidget);
    expect(tester.getRect(list), before);
    await unmountApp(tester);
  });

  testWidgets('mudar um filtro limpa a seleção do Extrato', (tester) async {
    await pumpApp(tester, db);
    await openStatement(tester);
    await tester.longPress(find.text('Pizza'));
    await settle(tester);

    await tester.enterText(find.byKey(const Key('transactions-search')), 'piz');
    await settle(tester);
    expect(find.text('1 selecionado'), findsNothing);

    await tester.longPress(find.text('Pizza'));
    await settle(tester);
    expect(find.text('1 selecionado'), findsOneWidget);
    Future<void> pickAccount(String label) async {
      await tapAndSettle(
        tester,
        find.byKey(const Key('transactions-advanced')),
      );
      final sheet = find.byType(BottomSheet);
      await tapAndSettle(
        tester,
        find.descendant(of: sheet, matching: find.text(label)),
      );
      Navigator.of(tester.element(sheet)).pop();
      await settle(tester);
    }

    await pickAccount('Nubank Cartão');
    expect(find.text('1 selecionado'), findsNothing);

    await tapAndSettle(tester, find.byTooltip('Mês anterior'));
    await pickAccount('Todas as contas');
    expect(shownMonth('Setembro'), findsOneWidget);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    for (final (screen, open) in [
      ('Início', openHome),
      ('Extrato', openStatement),
    ]) {
      testWidgets('$screen: mês legível em 320 dp a ${scale * 100}%', (
        tester,
      ) async {
        await pumpApp(tester, db);
        tester.view.physicalSize = const Size(320 * 3, 800 * 3);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await settle(tester);
        await open(tester);
        await tapAndSettle(tester, find.byTooltip('Mês anterior'));

        final label = shownMonth('Setembro');
        final paragraph = tester.renderObject<RenderParagraph>(label);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          paragraph.getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 8),
          ),
          hasLength(1),
        );
        final unscaled = paragraph.size.width / scale;
        expect(
          tester.getRect(label).width,
          greaterThanOrEqualTo(unscaled - 0.5),
          reason: 'nunca menor que a 100%',
        );
        expect(tester.getRect(label).left, greaterThanOrEqualTo(0));
        expect(
          tester.getRect(find.byTooltip('Próximo mês')).right,
          lessThanOrEqualTo(320),
        );
        if (screen == 'Extrato') {
          final title = find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Extrato'),
          );
          final heading = tester.renderObject<RenderParagraph>(title);
          expect(heading.didExceedMaxLines, isFalse);
          expect(
            heading.getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: 7),
            ),
            hasLength(1),
          );
          expect(
            tester
                .getRect(title)
                .overlaps(tester.getRect(find.byType(MonthSelector))),
            isFalse,
          );
        }
        await unmountApp(tester);
      });
    }
  }
}
