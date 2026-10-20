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

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late String card;
  late Map<SystemCategory, String> cat;

  /// F01: cartão Nubank, Lazer R$ 450 e Restaurantes R$ 600; Compras
  /// acompanhada sem teto.
  Future<void> seedF01() async {
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    cat = await CategoriesRepository(db).systemIds();
    final budgets = BudgetsRepository(db);
    for (final (key, cents) in [
      (SystemCategory.leisure, 45000),
      (SystemCategory.restaurants, 60000),
    ]) {
      await budgets.insert(
        Budget(
          id: 'teto-${key.name}',
          categoryId: cat[key]!,
          kind: BudgetKind.fixedAmount,
          amountCents: cents,
          validFrom: YearMonth(2026, 1),
        ),
      );
    }
  }

  setUp(() => db = openTestDatabase());

  testWidgets('F01 começo do mês: Acompanhados zerados e convite a lançar', (
    tester,
  ) async {
    await seedF01();
    await pumpApp(tester, db);

    expect(find.text('Outubro 2026'), findsOneWidget);
    expect(find.text('Acompanhados'), findsOneWidget);
    expect(find.text(r'R$ 0,00 de R$ 1.050,00'), findsOneWidget);
    expect(find.text(r'R$ 0,00 de R$ 450,00'), findsOneWidget);
    expect(find.text('Compras'), findsOneWidget);
    expect(
      find.text(
        'Nenhum gasto acompanhado ainda. Toque em + Lançar quando gastar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Lance seu primeiro gasto'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('lançar pelo "+" da linha atualiza o bloco e conta aguardando', (
    tester,
  ) async {
    await seedF01();
    await pumpApp(tester, db);

    await tester.tap(find.byTooltip('Lançar em Lazer'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('lancar-amount')), '8000');
    await tester.tap(find.text('Nubank Cartão'));
    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect(find.text(r'R$ 80,00 de R$ 1.050,00'), findsOneWidget);
    expect(find.text(r'R$ 80,00 de R$ 450,00'), findsOneWidget);
    expect(find.text('Dentro · 17%'), findsOneWidget);
    expect(find.text('1 lançamento aguardando fatura'), findsOneWidget);
    expect(find.text('Em andamento'), findsOneWidget);
    expect(find.text('Gastos em outubro'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto oculta valores e fica gravado', (
    tester,
  ) async {
    await seedF01();
    await pumpApp(tester, db);

    await tester.tap(find.byTooltip('Ocultar valores'));
    await settle(tester);

    expect(find.text(r'R$ 0,00 de R$ 450,00'), findsNothing);
    expect(find.text(r'R$ •••• de R$ ••••'), findsWidgets);
    expect((await SettingsRepository(db).get()).discreetMode, isTrue);
    await unmountApp(tester);
  });

  testWidgets('F08 faixa "Continuar recebimento" com a etapa do lote', (
    tester,
  ) async {
    await seedF01();
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'lote',
            accountId: Value(card),
            fileName: 'fatura.csv',
            fileHash: 'h',
            format: 'nubankCardCsv',
            status: BatchStatus.staging,
            wizardStep: const Value(3),
            createdAt: testToday,
          ),
        );
    await pumpApp(tester, db);

    expect(find.text('Continuar recebimento'), findsOneWidget);
    expect(find.text('Nubank Cartão, etapa Conciliar'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R12.3 mês passado sem fatura fica Parcial e diz o que falta', (
    tester,
  ) async {
    await seedF01();
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'set',
            accountId: card,
            origin: TransactionOrigin.manual,
            purchaseDate: DateTime.utc(2026, 9, 10),
            competence: YearMonth(2026, 9),
            cleanDescription: 'Cinema',
            amountCents: -5000,
            type: TransactionType.purchase,
            categoryId: Value(cat[SystemCategory.leisure]),
            recordStatus: RecordStatus.confirmed,
            reconciliationStatus: const Value(ReconciliationStatus.awaiting),
            createdAt: testToday,
          ),
        );
    await pumpApp(tester, db);
    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);

    expect(find.text('Setembro 2026'), findsOneWidget);
    expect(find.text('Parcial'), findsOneWidget);
    expect(
      find.textContaining('Falta a fatura do Nubank Cartão'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('"Gerenciar" abre Tetos e o mês não passa do corrente', (
    tester,
  ) async {
    await seedF01();
    await pumpApp(tester, db);

    final next = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right_rounded),
    );
    expect(next.onPressed, isNull);

    await tester.tap(find.text('Gerenciar'));
    await settle(tester);
    expect(
      find.text('Escolha o que acompanhar e defina tetos por categoria.'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });
}
