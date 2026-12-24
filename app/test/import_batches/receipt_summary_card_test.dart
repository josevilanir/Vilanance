import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/import_batches/application/batch_confirmation_service.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/import_batches/presentation/receipt_summary_card.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/shell/router.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/app_fonts.dart';
import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 30, 12);

final reviewFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-08,Padaria Sao Jose,18.40',
  '2026-10-12,PAG*BARDOZE,88.00',
]);

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  group('total de gastos do arquivo', () {
    late AppDatabase db;
    late ProviderContainer container;
    late BatchReconciliationService reconciliation;
    late BatchConfirmationService confirmation;
    late Map<SystemCategory, String> categories;
    late String card;

    setUp(() async {
      db = openTestDatabase();
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => today),
        ],
      );
      reconciliation = container.read(batchReconciliationServiceProvider);
      confirmation = container.read(batchConfirmationServiceProvider);
      categories = await CategoriesRepository(db).systemIds();
      card = await AccountsRepository(db).create(
        name: 'Nubank Cartão',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        now: DateTime.utc(2026, 1, 1),
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<String> received(StatementFile file) async {
      final batchId =
          (await container.read(receiveServiceProvider).start(file)
                  as ReceiveStarted)
              .batchId;
      await reconciliation.ensureReconciled(batchId);
      return batchId;
    }

    Future<int> total(String batchId) async =>
        (await confirmation.summary(batchId)).fileSpentCents;

    Future<TransactionRow> importedRow(String original) => (db.select(
      db.transactions,
    )..where((t) => t.originalDescription.equals(original))).getSingle();

    Future<void> rewrite(String original, TransactionsCompanion changes) async {
      final row = await importedRow(original);
      await (db.update(
        db.transactions,
      )..where((t) => t.id.equals(row.id))).write(changes);
    }

    test('R2.1 soma só os gastos do arquivo, em centavos', () async {
      final batchId = await received(
        cardCsv(['2026-10-04,Cinemark,10.00', '2026-10-05,Uber *Trip,20.50']),
      );
      expect(await total(batchId), 3050);
    });

    test('R2.1 pagamento de fatura não é gasto', () async {
      final batchId = await received(
        cardCsv([
          '2026-10-04,Cinemark,10.00',
          '2026-10-05,Pagamento recebido,-300.00',
        ]),
      );
      expect(await total(batchId), 1000);
    });

    test('R2.2 transferência própria fica fora do total', () async {
      final batchId = await received(
        cardCsv(['2026-10-04,Cinemark,10.00', '2026-10-05,Uber *Trip,20.00']),
      );
      await rewrite(
        'Uber *Trip',
        const TransactionsCompanion(ownTransfer: Value(true)),
      );
      expect(await total(batchId), 1000);
    });

    test('R2.3 entrada não entra no total de gastos', () async {
      final batchId = await received(
        cardCsv(['2026-10-04,Cinemark,10.00', '2026-10-05,Uber *Trip,20.00']),
      );
      await rewrite(
        'Uber *Trip',
        const TransactionsCompanion(
          type: Value(TransactionType.income),
          amountCents: Value(2000),
        ),
      );
      expect(await total(batchId), 1000);
    });

    test('R2.4 estorno abate do total', () async {
      final batchId = await received(
        cardCsv([
          '2026-10-04,Cinemark,100.00',
          '2026-10-05,Estorno Cinemark,-30.00',
        ]),
      );
      expect(await total(batchId), 7000);
    });

    test('R11.7 par de valor divergente conta o valor do arquivo', () async {
      await container
          .read(manualEntryServiceProvider)
          .save(
            ManualEntryDraft(
              amountCents: 8000,
              categoryId: categories[SystemCategory.leisure],
              accountId: card,
              date: DateTime.utc(2026, 10, 12),
              description: 'Bar do Zé',
            ),
          );
      final batchId = await received(
        cardCsv(['2026-10-12,PAG*BARDOZE,88.00', '2026-10-13,Cinemark,37.50']),
      );
      final summary = await confirmation.summary(batchId);
      expect(summary.mergedCount, 1);
      expect(summary.fileSpentCents, 8800 + 3750);
    });

    test('R4.4 item desmarcado não entra no total', () async {
      final batchId = await received(
        cardCsv(['2026-10-04,Cinemark,10.00', '2026-10-05,Uber *Trip,20.00']),
      );
      final uber = await importedRow('Uber *Trip');
      await reconciliation.setIncluded(uber.id, included: false);
      expect(await total(batchId), 1000);
    });

    test('R5.3 "já existe" fica fora da contagem e do total', () async {
      final first = await received(cardCsv(['2026-10-04,Cinemark,10.00']));
      await confirmation.confirm(first);
      final second = await received(
        cardCsv([
          '2026-10-04,Cinemark,10.00',
          '2026-10-05,Uber *Trip,20.00',
        ], name: 'segunda.csv'),
      );
      final summary = await confirmation.summary(second);
      expect(summary.newCount + summary.mergedCount, 1);
      expect(summary.fileSpentCents, 2000);
    });

    test('R1.1 arquivo de dois meses soma o arquivo inteiro', () async {
      final batchId = await received(
        cardCsv(['2026-09-26,Ifd*Ifood,45.90', '2026-10-04,Cinemark,10.00']),
      );
      expect(await total(batchId), 4590 + 1000);
    });

    test('R4.3 o total não mexe nas somas do mês antes de confirmar', () async {
      final batchId = await received(cardCsv(['2026-10-04,Cinemark,10.00']));
      await total(batchId);
      final ledger = await TransactionsRepository(
        db,
      ).ledgerFor(YearMonth(2026, 10));
      expect(summarizeMonth(YearMonth(2026, 10), ledger).spentCents, 0);
    });
  });

  group('card de resumo do recebimento', () {
    late AppDatabase db;
    late String card;
    late Map<SystemCategory, String> cat;

    Future<void> seed({bool withBar = true}) async {
      db = openTestDatabase();
      cat = await CategoriesRepository(db).systemIds();
      card = await AccountsRepository(db).create(
        name: 'Nubank Cartão',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        now: DateTime.utc(2026, 1, 1),
      );
      if (!withBar) return;
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'bar',
              accountId: card,
              origin: TransactionOrigin.manual,
              purchaseDate: DateTime.utc(2026, 10, 12),
              competence: YearMonth(2026, 10),
              cleanDescription: 'Bar do Zé',
              amountCents: -8000,
              type: TransactionType.purchase,
              categoryId: Value(cat[SystemCategory.leisure]),
              recordStatus: RecordStatus.confirmed,
              reconciliationStatus: const Value(ReconciliationStatus.awaiting),
              createdAt: DateTime.utc(2026, 10, 12),
            ),
          );
    }

    Future<void> budget(String id, SystemCategory category, int limit) => db
        .into(db.budgets)
        .insert(
          BudgetsCompanion.insert(
            id: id,
            categoryId: cat[category]!,
            kind: BudgetKind.fixedAmount,
            amountCents: Value(limit),
            validFrom: YearMonth(2026, 1),
          ),
        );

    Future<void> reach(WidgetTester tester, StatementFile file) async {
      await pumpApp(
        tester,
        db,
        today: today,
        files: FakeStatementFileSource()..nextPick = file,
      );
      unawaited(
        ProviderScope.containerOf(
          tester.element(find.byType(VilananceApp)),
        ).read(routerProvider).push(Routes.receipt),
      );
      await settle(tester);
      await tester.tap(find.text('Escolher arquivo'));
      await settle(tester);
    }

    Future<void> see(WidgetTester tester, Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(finder);
      await settle(tester);
    }

    Future<void> openDetails(WidgetTester tester) async {
      final button = find.textContaining('Ver todos os');
      await see(tester, button);
      await tester.tap(button);
      await settle(tester);
    }

    testWidgets('mostra lidos, unidos aos seus e o total de gastos', (
      tester,
    ) async {
      await seed();
      await reach(tester, reviewFile);
      expect(find.byType(ReceiptSummaryCard), findsOneWidget);
      expect(find.text('4 lançamentos'), findsOneWidget);
      expect(find.text('1 unido aos seus'), findsOneWidget);
      expect(find.text(r'R$ 189,80 em gastos'), findsOneWidget);
      expect(
        find.text('4 lidos · 1 unido aos seus lançamentos · 3 novos'),
        findsNothing,
      );
      await unmountApp(tester);
    });

    testWidgets('sem manual unido, a linha "unidos aos seus" some', (
      tester,
    ) async {
      await seed(withBar: false);
      await reach(tester, reviewFile);
      expect(find.text('4 lançamentos'), findsOneWidget);
      expect(find.textContaining('aos seus'), findsNothing);
      expect(find.text(r'R$ 189,80 em gastos'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('um lançamento só fica no singular', (tester) async {
      await seed(withBar: false);
      await reach(tester, cardCsv(['2026-10-04,Cinemark,10.00']));
      expect(find.text('1 lançamento'), findsOneWidget);
      expect(find.text(r'R$ 10,00 em gastos'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R13.5 modo discreto esconde o total de gastos', (
      tester,
    ) async {
      await seed();
      await SettingsRepository(
        db,
      ).update(const AppSettingsCompanion(discreetMode: Value(true)));
      await reach(tester, reviewFile);
      expect(find.text(r'R$ •••• em gastos'), findsOneWidget);
      expect(find.textContaining('189,80'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('o leitor de tela lê o card como um bloco só', (tester) async {
      final handle = tester.ensureSemantics();
      await seed();
      await reach(tester, reviewFile);
      final label = tester
          .getSemantics(
            find.descendant(
              of: find.byType(ReceiptSummaryCard),
              matching: find.byType(MergeSemantics),
            ),
          )
          .label;
      expect(label, contains(r'R$ 189,80 em gastos'));
      expect(label, contains('4 lançamentos'));
      expect(label, contains('1 unido aos seus'));
      handle.dispose();
      await unmountApp(tester);
    });

    testWidgets('R10.8 só o teto que muda de faixa fica sob o card', (
      tester,
    ) async {
      await seed();
      await budget('lazer', SystemCategory.leisure, 12000);
      await budget('comida', SystemCategory.restaurants, 100000);
      await reach(tester, reviewFile);
      tester.view.physicalSize = const Size(400 * 3, 3000 * 3);
      await settle(tester);

      final cardTop = tester.getTopLeft(find.byType(ReceiptSummaryCard)).dy;
      final impact = find.text('Impacto nos tetos');
      expect(impact, findsOneWidget);
      expect(tester.getTopLeft(impact).dy, greaterThan(cardTop));
      final leisure = find.textContaining('Lazer ·');
      expect(leisure, findsOneWidget);
      expect(
        tester.getTopLeft(leisure).dy,
        greaterThan(tester.getTopLeft(impact).dy),
      );
      expect(find.textContaining('Restaurantes e Delivery ·'), findsNothing);

      expect(find.text('Outros tetos'), findsNothing);
      await openDetails(tester);
      final others = find.text('Outros tetos');
      expect(others, findsOneWidget);
      final food = find.textContaining('Restaurantes e Delivery ·');
      expect(food, findsOneWidget);
      expect(
        tester.getTopLeft(food).dy,
        greaterThan(tester.getTopLeft(others).dy),
      );
      expect(find.textContaining('Lazer ·'), findsOneWidget);
      expect(find.text('Impacto nos tetos'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('sem teto que mude de faixa não há "Impacto nos tetos"', (
      tester,
    ) async {
      await seed();
      await budget('comida', SystemCategory.restaurants, 100000);
      await reach(tester, reviewFile);
      expect(find.text('Impacto nos tetos'), findsNothing);
      expect(find.textContaining('Restaurantes e Delivery ·'), findsNothing);

      await openDetails(tester);
      await see(tester, find.text('Impacto nos tetos'));
      expect(find.text('Impacto nos tetos'), findsOneWidget);
      expect(find.text('Outros tetos'), findsNothing);
      expect(find.textContaining('Restaurantes e Delivery ·'), findsOneWidget);
      await unmountApp(tester);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('o card é legível em 320 dp a ${scale}x', (tester) async {
        await seed();
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await reach(tester, reviewFile);
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        await settle(tester);
        expect(tester.takeException(), isNull);

        RenderParagraph paragraph(String text) =>
            tester.renderObject<RenderParagraph>(find.text(text));
        void expectWord(String text, int from, int to) {
          final p = paragraph(text);
          expect(p.didExceedMaxLines, isFalse, reason: text);
          for (final box in p.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length),
          )) {
            expect(box.right, lessThanOrEqualTo(p.size.width), reason: text);
          }
          expect(
            p.getBoxesForSelection(
              TextSelection(baseOffset: from, extentOffset: to),
            ),
            hasLength(1),
            reason: text,
          );
        }

        expectWord(r'R$ 189,80 em gastos', 13, 19);
        expectWord(r'R$ 189,80 em gastos', 3, 9);
        expectWord('4 lançamentos', 2, 13);
        expectWord('1 unido aos seus', 2, 7);
        final cardRect = tester.getRect(find.byType(ReceiptSummaryCard));
        for (final text in [
          r'R$ 189,80 em gastos',
          '4 lançamentos',
          '1 unido aos seus',
        ]) {
          final rect = tester.getRect(find.text(text));
          expect(rect.left, greaterThanOrEqualTo(cardRect.left), reason: text);
          expect(rect.right, lessThanOrEqualTo(cardRect.right), reason: text);
        }
        expect(tester.takeException(), isNull);
        await unmountApp(tester);
      });
    }
  });
}
