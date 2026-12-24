import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/budgets/presentation/budget_tiles.dart';
import 'package:vilanance/budgets/presentation/budgets_screen.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/category_badge.dart';
import 'package:vilanance/transactions/presentation/detail/apply_scope_dialog.dart';
import 'package:vilanance/transactions/presentation/list/category_filter_row.dart';
import 'package:vilanance/transactions/presentation/list/transaction_tile.dart';
import 'package:vilanance/transactions/presentation/list/transactions_screen.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    final account = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    final categories = await CategoriesRepository(db).systemIds();
    Future<void> insert(
      String description,
      SystemCategory? category,
      TransactionType type,
    ) => db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: description,
            accountId: account,
            origin: TransactionOrigin.manual,
            purchaseDate: DateTime.utc(2026, 10, 12),
            competence: YearMonth(2026, 10),
            cleanDescription: description,
            amountCents: -4500,
            type: type,
            categoryId: Value(categories[category]),
            recordStatus: RecordStatus.confirmed,
            reconciliationStatus: const Value(ReconciliationStatus.awaiting),
            createdAt: testToday,
          ),
        );
    await insert('Cinema', SystemCategory.leisure, TransactionType.purchase);
    await insert('Avulso', null, TransactionType.purchase);
    await insert('Fatura', null, TransactionType.billPayment);
    await BudgetsRepository(db).insert(
      Budget(
        id: 'b',
        categoryId: categories[SystemCategory.leisure]!,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
  });

  Finder badgeIn(Finder parent, IconData icon) => find.descendant(
    of: parent,
    matching: find.ancestor(
      of: find.byIcon(icon),
      matching: find.byType(CategoryBadge),
    ),
  );

  Finder tile(String name) => find.widgetWithText(TransactionTile, name);

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen,
    double scale,
  ) async {
    tester.view.physicalSize = const Size(320, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => testToday),
        ],
        child: MaterialApp(theme: buildTheme(Brightness.light), home: screen),
      ),
    );
    await settle(tester);
  }

  testWidgets('T03 mostra o ícone da categoria e alinha todas as linhas', (
    tester,
  ) async {
    await pumpApp(tester, db);
    await tapAndSettle(tester, find.text('Extrato').last);

    final leisure = badgeIn(tile('Cinema'), Icons.local_activity_rounded);
    expect(tester.getSize(leisure), const Size.square(40));
    expect(badgeIn(tile('Avulso'), Icons.category_rounded), findsOneWidget);
    expect(
      find.descendant(of: tile('Fatura'), matching: find.byType(CategoryBadge)),
      findsNothing,
    );
    final left = tester.getTopLeft(find.text('Cinema')).dx;
    expect(tester.getTopLeft(find.text('Avulso')).dx, left);
    expect(tester.getTopLeft(find.text('Fatura')).dx, left);

    await tester.longPress(find.text('Cinema'));
    await settle(tester);
    expect(find.byIcon(Icons.check_box_rounded), findsOneWidget);
    expect(tester.getTopLeft(find.text('Cinema')).dx, left);
    await unmountApp(tester);
  });

  testWidgets('T04 mostra o ícone na linha e na escolha da categoria', (
    tester,
  ) async {
    await pumpApp(tester, db);
    await tapAndSettle(tester, find.text('Extrato').last);
    await tapAndSettle(tester, find.text('Cinema'));

    final icon = find.ancestor(
      of: find.byIcon(Icons.local_activity_rounded).last,
      matching: find.byType(CategoryBadge),
    );
    expect(tester.getSize(icon), const Size.square(32));
    await tapAndSettle(tester, find.text('Lazer').last);
    final option = badgeIn(
      find.widgetWithText(ListTile, 'Mercado'),
      Icons.shopping_cart_rounded,
    );
    expect(tester.getSize(option), const Size.square(32));
    await unmountApp(tester);
  });

  testWidgets('T06 mostra o ícone no chip da categoria', (tester) async {
    await pumpApp(tester, db);
    await tapAndSettle(tester, find.byKey(const Key('bottom-bar-launch')));

    expect(
      badgeIn(
        find.byKey(const Key('category-Lazer')),
        Icons.local_activity_rounded,
      ),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('T09 mostra o ícone em cada categoria', (tester) async {
    await pumpApp(tester, db);
    await tapAndSettle(tester, find.text('Ajustes').last);
    await tapAndSettle(tester, find.text('Categorias'));

    final leisure = badgeIn(
      find.widgetWithText(ListTile, 'Lazer'),
      Icons.local_activity_rounded,
    );
    expect(tester.getSize(leisure), const Size.square(40));
    await unmountApp(tester);
  });

  testWidgets('T03 na fileira de categorias, "Todas" alinha com as outras', (
    tester,
  ) async {
    await pumpApp(tester, db);
    await tapAndSettle(tester, find.text('Extrato').last);

    final row = find.byType(CategoryFilterRow);
    final all = find.descendant(of: row, matching: find.text('Todas'));
    final leisure = find.descendant(of: row, matching: find.text('Lazer'));
    expect(tester.getTopLeft(all).dy, tester.getTopLeft(leisure).dy);
    expect(
      tester.getSize(badgeIn(row, Icons.local_activity_rounded)),
      const Size.square(48),
    );
    await unmountApp(tester);
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('T12 não acompanhada continua legível em 320 dp a $scale', (
      tester,
    ) async {
      await pumpScreen(tester, const BudgetsScreen(), scale);

      final row = find.widgetWithText(UntrackedBudgetTile, 'Mercado');
      Finder inRow(String label) =>
          find.descendant(of: row, matching: find.text(label));
      final name = tester.getRect(inRow('Mercado'));
      expect(name.width, greaterThanOrEqualTo(60 * scale));
      expect(name.height, lessThan(30 * scale));
      expect(
        tester.getRect(inRow('Acompanhar')).top,
        greaterThanOrEqualTo(name.bottom),
      );
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
      await db.close();
    });
  }

  testWidgets('T04 o diálogo de escopo não parte o nome da categoria', (
    tester,
  ) async {
    final rows = await db.select(db.categories).get();
    CategoryRow named(String name) => rows.firstWhere((c) => c.name == name);
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showApplyScopeDialog(
            context,
            merchant: 'Cinemark',
            affected: 3,
            from: named('Lazer'),
            to: named('Mercado'),
          ),
          child: const Text('abrir'),
        ),
      ),
      1,
    );
    await tapAndSettle(tester, find.text('abrir'));

    for (final name in ['Lazer', 'Mercado']) {
      expect(tester.getSize(find.text(name)).height, lessThan(30));
    }
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
    await db.close();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T03 a descrição continua legível em 320 dp a $scale', (
      tester,
    ) async {
      await pumpScreen(tester, const TransactionsScreen(), scale);

      expect(
        tester.getSize(find.text('Cinema')).width,
        greaterThanOrEqualTo(60 * scale),
      );
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
      await db.close();
    });

    testWidgets('T12 o nome continua legível em 320 dp a $scale', (
      tester,
    ) async {
      await pumpScreen(tester, const BudgetsScreen(), scale);

      final row = find.widgetWithText(TrackedBudgetTile, 'Lazer');
      expect(
        tester.getSize(badgeIn(row, Icons.local_activity_rounded)),
        const Size.square(40),
      );
      expect(
        tester
            .getSize(find.descendant(of: row, matching: find.text('Lazer')))
            .width,
        greaterThanOrEqualTo(60 * scale),
      );
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
      await db.close();
    });
  }
}
