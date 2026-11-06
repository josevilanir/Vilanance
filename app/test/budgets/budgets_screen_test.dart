import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

final oct = YearMonth(2026, 10);

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late Map<SystemCategory, String> cat;
  late String wallet;

  Future<void> spend(SystemCategory category, int cents, DateTime date) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: 'tx-${category.name}-${date.month}-$cents',
          accountId: wallet,
          origin: TransactionOrigin.manual,
          purchaseDate: date,
          competence: YearMonth.of(date),
          cleanDescription: 'Gasto',
          amountCents: -cents,
          type: TransactionType.purchase,
          categoryId: Value(cat[category]),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.none),
          createdAt: date,
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    cat = await CategoriesRepository(db).systemIds();
    wallet = (await AccountsRepository(db).wallet()).id;
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(referenceIncomeCents: Value(800000)));
    final budgets = BudgetsRepository(db);
    await budgets.insert(
      Budget(
        id: 'lazer',
        categoryId: cat[SystemCategory.leisure]!,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
    await budgets.insert(
      Budget(
        id: 'restaurantes',
        categoryId: cat[SystemCategory.restaurants]!,
        kind: BudgetKind.percentOfIncome,
        basisPoints: 1000,
        validFrom: YearMonth(2026, 1),
      ),
    );
    await spend(SystemCategory.leisure, 28000, DateTime.utc(2026, 10, 5));
    await spend(SystemCategory.leisure, 10000, DateTime.utc(2026, 9, 12));
    await spend(SystemCategory.groceries, 31000, DateTime.utc(2026, 10, 6));
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Gerenciar'));
    await settle(tester);
    expect(find.text('Tetos e acompanhamento'), findsOneWidget);
  }

  Future<void> openEditor(WidgetTester tester, String category) async {
    await tester.tap(find.text(category).last);
    await settle(tester);
    expect(find.text('Teto de $category'), findsOneWidget);
  }

  testWidgets('R10.3 cabeçalho mostra a base e a soma dos tetos', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(r'Renda de referência: R$ 8.000,00'), findsOneWidget);
    expect(find.text(r'Soma dos tetos: R$ 1.250,00'), findsOneWidget);
    expect(find.text(r'R$ 280,00 de R$ 450,00'), findsOneWidget);
    expect(find.text('10% das entradas'), findsOneWidget);
    expect(find.text('Sem teto'), findsOneWidget); // Compras
    expect(find.text(r'Neste mês: R$ 310,00'), findsOneWidget); // Mercado
    await unmountApp(tester);
  });

  testWidgets('R10.3 renda de referência: mudar, apagar e a base acompanha', (
    tester,
  ) async {
    Future<void> type(String typed) async {
      await tester.tap(find.text('Renda de referência'));
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('input-dialog-field')),
        typed,
      );
      await tester.tap(find.text('Salvar'));
      await settle(tester);
    }

    await open(tester);
    expect(find.text(r'R$ 8.000,00'), findsOneWidget);

    await type('500000');
    expect(find.text(r'R$ 5.000,00'), findsOneWidget);
    expect(find.text(r'Renda de referência: R$ 5.000,00'), findsOneWidget);
    expect((await SettingsRepository(db).get()).referenceIncomeCents, 500000);

    await type('');
    expect(find.text('Não informada'), findsOneWidget);
    // No cabeçalho e no teto de 10%, que ficou sem base.
    expect(find.text('Aguardando entradas'), findsNWidgets(2));
    expect((await SettingsRepository(db).get()).referenceIncomeCents, isNull);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Gerenciar'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto: a renda não aparece nem ao tocar', (
    tester,
  ) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await open(tester);
    expect(find.textContaining('8.000,00'), findsNothing);

    await tester.tap(find.text('Renda de referência'));
    await settle(tester);
    expect(find.byKey(const Key('input-dialog-field')), findsNothing);
    expect(find.textContaining('8.000,00'), findsNothing);
    expect(
      find.text('Desligue o modo discreto para editar a renda.'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto: sem renda, ainda dá para informar', (
    tester,
  ) async {
    await SettingsRepository(db).update(
      const AppSettingsCompanion(
        discreetMode: Value(true),
        referenceIncomeCents: Value(null),
      ),
    );
    await open(tester);
    await tester.tap(find.text('Renda de referência'));
    await settle(tester);
    expect(find.byKey(const Key('input-dialog-field')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R10.6 editor de valor fixo: conversão, média e vigência', (
    tester,
  ) async {
    await open(tester);
    await openEditor(tester, 'Lazer');
    // Só setembro tem dados entre os 3 meses anteriores.
    expect(find.text(r'Média dos últimos 3 meses: R$ 100,00'), findsOneWidget);
    expect(
      find.text('Vale a partir de outubro. Os meses anteriores não mudam.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('teto-valor')), '50000');
    await settle(tester);
    expect(find.text('= 6,25% da base'), findsOneWidget);
    await tester.tap(find.text('Salvar teto'));
    await settle(tester);

    expect(find.text(r'R$ 280,00 de R$ 500,00'), findsOneWidget);
    final all = await BudgetsRepository(db).all();
    final leisure = cat[SystemCategory.leisure]!;
    expect(activeBudget(leisure, oct, all)!.amountCents, 50000);
    expect(activeBudget(leisure, YearMonth(2026, 9), all)!.amountCents, 45000);
    await unmountApp(tester);
  });

  testWidgets('R10.7 percentual: conversão e aviso acima de 100%', (
    tester,
  ) async {
    await open(tester);
    await openEditor(tester, 'Lazer');
    await tester.tap(find.text('Percentual'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('teto-percentual')), '95');
    await settle(tester);
    expect(find.text(r'= R$ 7.600,00 por mês'), findsOneWidget);
    expect(
      find.text('Os tetos em % passam de 100% das entradas.'),
      findsOneWidget,
    );
    // R10.7: pode salvar mesmo assim.
    await tester.tap(find.text('Salvar teto'));
    await settle(tester);
    expect(
      find.text('Os tetos em % passam de 100% das entradas.'),
      findsOneWidget,
    );
    expect(find.text('95% das entradas'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('"Sem teto" mantém a categoria acompanhada', (tester) async {
    await open(tester);
    await openEditor(tester, 'Lazer');
    await tester.tap(find.widgetWithText(TextButton, 'Sem teto'));
    await settle(tester);
    expect(find.text(r'R$ 280,00 de R$ 450,00'), findsNothing);
    expect(find.text('Sem teto'), findsNWidgets(2)); // Lazer e Compras
    await unmountApp(tester);
  });

  testWidgets('R3.4 deixar de acompanhar encerra o teto', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Ações de Lazer'));
    await settle(tester);
    await tester.tap(find.text('Deixar de acompanhar'));
    await settle(tester);
    await tester.tap(find.text('Deixar de acompanhar').last);
    await settle(tester);

    expect(find.text(r'Neste mês: R$ 280,00'), findsOneWidget);
    final all = await BudgetsRepository(db).all();
    expect(activeBudget(cat[SystemCategory.leisure]!, oct, all), isNull);
    await unmountApp(tester);
  });

  testWidgets('R3.1 acompanhar uma categoria não acompanhada', (tester) async {
    await open(tester);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Acompanhar Mercado'),
      200,
    );
    await tester.tap(find.bySemanticsLabel('Acompanhar Mercado'));
    await settle(tester);
    expect(find.text(r'Neste mês: R$ 310,00'), findsNothing);
    await tester.scrollUntilVisible(find.text(r'R$ 310,00'), -200);
    expect(find.text(r'R$ 310,00'), findsOneWidget);
    expect(find.text('Sem teto'), findsNWidgets(2)); // Mercado e Compras
    await unmountApp(tester);
  });
}
