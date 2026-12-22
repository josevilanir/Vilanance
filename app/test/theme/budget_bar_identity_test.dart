import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/theme/components.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

const _leisureName = 'Lazer';
const _restaurantsName = 'Restaurantes e Delivery';
const _tallScreen = Size(412 * 3, 3000 * 3);

State<StatefulWidget> _barBelow(WidgetTester tester, Finder label) {
  final labelTop = tester.getTopLeft(label).dy;
  final bars = find.byType(BudgetBar);
  final below = [
    for (var i = 0; i < bars.evaluate().length; i++)
      if (tester.getTopLeft(bars.at(i)).dy > labelTop) bars.at(i),
  ]..sort((a, b) => tester.getTopLeft(a).dy.compareTo(tester.getTopLeft(b).dy));
  return tester.state(below.first);
}

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late Map<SystemCategory, String> categories;
  late String wallet;
  late String bank;

  Future<void> spend(
    String id,
    SystemCategory category,
    int cents, {
    String? account,
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: account ?? wallet,
          origin: TransactionOrigin.manual,
          purchaseDate: testToday,
          competence: YearMonth.of(testToday),
          cleanDescription: 'Gasto',
          amountCents: -cents,
          type: TransactionType.purchase,
          categoryId: Value(categories[category]),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.none),
          createdAt: testToday,
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    categories = await CategoriesRepository(db).systemIds();
    final accounts = AccountsRepository(db);
    wallet = (await accounts.wallet()).id;
    bank = await accounts.create(
      name: 'Banco Teste',
      institution: Institution.nubank,
      kind: AccountKind.checking,
      now: testToday,
    );
    for (final (category, limit) in [
      (SystemCategory.leisure, 45000),
      (SystemCategory.restaurants, 30000),
    ]) {
      await BudgetsRepository(db).insert(
        Budget(
          id: 'teto-${category.name}',
          categoryId: categories[category]!,
          kind: BudgetKind.fixedAmount,
          amountCents: limit,
          validFrom: YearMonth(2026, 1),
        ),
      );
    }
    await spend('lazer', SystemCategory.leisure, 36000);
    await spend('jantar', SystemCategory.restaurants, 21000, account: bank);
  });

  testWidgets('T02 cada barra acompanha a sua categoria quando a ordem muda', (
    tester,
  ) async {
    await pumpApp(tester, db);
    final leisure = find.text(_leisureName).first;
    final restaurants = find.text(_restaurantsName).first;
    final leisureBar = _barBelow(tester, leisure);
    final restaurantsBar = _barBelow(tester, restaurants);
    expect(
      tester.getTopLeft(leisure).dy,
      lessThan(tester.getTopLeft(restaurants).dy),
    );

    await spend('outro-jantar', SystemCategory.restaurants, 7500);
    await settle(tester);

    expect(
      tester.getTopLeft(leisure).dy,
      greaterThan(tester.getTopLeft(restaurants).dy),
    );
    expect(_barBelow(tester, leisure), same(leisureBar));
    expect(_barBelow(tester, restaurants), same(restaurantsBar));
    await unmountApp(tester);
  });

  testWidgets('T02 cada barra acompanha a sua conta quando a ordem muda', (
    tester,
  ) async {
    await pumpApp(tester, db);
    tester.view.physicalSize = _tallScreen;
    await settle(tester);
    final walletName = find.text('Carteira');
    final bankName = find.text('Banco Teste');
    final walletBar = _barBelow(tester, walletName);
    final bankBar = _barBelow(tester, bankName);
    expect(
      tester.getTopLeft(walletName).dy,
      lessThan(tester.getTopLeft(bankName).dy),
    );

    await spend('mercado', SystemCategory.groceries, 50000, account: bank);
    await settle(tester);

    expect(
      tester.getTopLeft(walletName).dy,
      greaterThan(tester.getTopLeft(bankName).dy),
    );
    expect(_barBelow(tester, walletName), same(walletBar));
    expect(_barBelow(tester, bankName), same(bankBar));
    await unmountApp(tester);
  });

  testWidgets('T12 deixar de acompanhar não passa a barra para a seguinte', (
    tester,
  ) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Gerenciar'));
    await settle(tester);
    final names = [find.text(_leisureName), find.text(_restaurantsName)]
      ..sort(
        (a, b) => tester.getTopLeft(a).dy.compareTo(tester.getTopLeft(b).dy),
      );
    final secondBar = _barBelow(tester, names.last);
    final first = tester.widget<Text>(names.first).data == _leisureName
        ? SystemCategory.leisure
        : SystemCategory.restaurants;

    await CategoriesRepository(
      db,
    ).setTracked(categories[first]!, tracked: false);
    await settle(tester);

    expect(_barBelow(tester, names.last), same(secondBar));
    await unmountApp(tester);
  });
}
