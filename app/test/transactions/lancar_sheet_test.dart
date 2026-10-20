import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('bottom-bar-launch')));
    await settle(tester);
  }

  Future<List<TransactionRow>> rows(AppDatabase db) =>
      db.select(db.transactions).get();

  testWidgets('T06 sem valor e sem categoria mostra os erros e não grava', (
    tester,
  ) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);
    await openSheet(tester);

    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect(find.text('Informe o valor'), findsOneWidget);
    expect(find.text('Escolha a categoria'), findsOneWidget);
    expect(await rows(db), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('T06 salvar grava na Carteira e Desfazer apaga', (tester) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);
    await openSheet(tester);

    await tester.enterText(find.byKey(const Key('lancar-amount')), '3700');
    await tester.tap(find.byKey(const Key('category-Lazer')));
    await settle(tester);
    expect(find.text('Dinheiro: não será conferido'), findsOneWidget);

    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text(r'Lazer: R$ 37,00 salvo'), findsOneWidget);
    final saved = (await rows(db)).single;
    expect(saved.amountCents, -3700);
    expect(saved.reconciliationStatus, ReconciliationStatus.none);

    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(await rows(db), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R10.9 prévia do teto ao digitar o valor', (tester) async {
    final db = openTestDatabase();
    final leisure = (await CategoriesRepository(
      db,
    ).systemIds())[SystemCategory.leisure]!;
    await BudgetsRepository(db).insert(
      Budget(
        id: 'teto',
        categoryId: leisure,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
    await pumpApp(tester, db);
    await openSheet(tester);

    await tester.tap(find.byKey(const Key('category-Lazer')));
    await tester.enterText(find.byKey(const Key('lancar-amount')), '3700');
    await settle(tester);

    expect(
      find.text(r'Lazer: R$ 0,00 → R$ 37,00 de R$ 450,00 (8%)'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('Salvar e lançar outro mantém a sheet aberta e limpa o valor', (
    tester,
  ) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);
    await openSheet(tester);

    await tester.enterText(find.byKey(const Key('lancar-amount')), '1250');
    await tester.tap(find.byKey(const Key('category-Compras')));
    await tester.tap(find.text('Salvar e lançar outro'));
    await settle(tester);

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('12,50'), findsNothing);
    expect(await rows(db), hasLength(1));
    await unmountApp(tester);
  });
}
