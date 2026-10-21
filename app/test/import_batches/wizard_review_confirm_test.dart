import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/shell/router.dart';

import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 30, 12);

final octoberFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-08,Padaria Sao Jose,18.40',
  '2026-10-12,PAG*BARDOZE,88.00',
]);

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late String card;
  late Map<SystemCategory, String> cat;

  Future<void> manual(String id, String name, int cents, int day) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: card,
          origin: TransactionOrigin.manual,
          purchaseDate: DateTime.utc(2026, 10, day),
          competence: YearMonth(2026, 10),
          cleanDescription: name,
          amountCents: -cents,
          type: TransactionType.purchase,
          categoryId: Value(cat[SystemCategory.leisure]),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.awaiting),
          createdAt: DateTime.utc(2026, 10, day),
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    cat = await CategoriesRepository(db).systemIds();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 1),
    );
    await manual('cinema', 'Cinema', 3750, 4);
    await manual('bar', 'Bar do Zé', 8000, 12);
  });

  Future<void> reachStep(WidgetTester tester, int step) async {
    await pumpApp(
      tester,
      db,
      today: today,
      files: FakeStatementFileSource()..nextPick = octoberFile,
    );
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
    await tester.tap(find.text('Escolher arquivo'));
    await settle(tester);
    for (var i = 2; i < step; i++) {
      await tester.tap(find.text('Continuar'));
      await settle(tester);
    }
  }

  Future<TransactionRow> imported(String original) => (db.select(
    db.transactions,
  )..where((t) => t.originalDescription.equals(original))).getSingle();

  group('Etapa 4 Revisar', () {
    testWidgets('só os novos aparecem; os unidos já têm categoria', (
      tester,
    ) async {
      await reachStep(tester, 4);
      expect(find.text('Revisar'), findsNWidgets(2));
      expect(find.text('iFood'), findsOneWidget);
      expect(find.text('Padaria Sao Jose'), findsOneWidget);
      expect(find.text('Bar do Zé'), findsNothing);
      expect(
        find.text('Itens sem categoria vão para “Outros” ao confirmar.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Sem categoria 1'));
      await settle(tester);
      expect(find.text('iFood'), findsNothing);
      expect(find.text('Padaria Sao Jose'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R5.4 desmarcar tira o item do lote', (tester) async {
      await reachStep(tester, 4);
      await tester.tap(find.byType(Checkbox).first);
      await settle(tester);
      expect((await imported('Ifd*Ifood')).includedInBatch, isFalse);
      await unmountApp(tester);
    });

    testWidgets('R7.2 categorizar um item novo', (tester) async {
      await reachStep(tester, 4);
      await tester.tap(find.text('Sem categoria'));
      await settle(tester);
      await tester.tap(find.text('Mercado'));
      await settle(tester);
      // D01 (R7.2): o app sempre pergunta o alcance.
      await tester.tap(find.text('Só este'));
      await tester.tap(find.text('Aplicar'));
      await settle(tester);
      expect(
        (await imported('Padaria Sao Jose')).categoryId,
        cat[SystemCategory.groceries],
      );
      await unmountApp(tester);
    });

    testWidgets('R4.10 "Esqueceu algo?" lança em staging no lote', (
      tester,
    ) async {
      await reachStep(tester, 4);
      await tester.tap(find.text('Esqueceu algo? Adicionar lançamento'));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('lancar-amount')), '4500');
      await tester.tap(find.byKey(const Key('category-Lazer')));
      await tester.tap(find.byKey(const Key('lancar-save')));
      await settle(tester);

      final batch = await db.select(db.importBatches).getSingle();
      final added =
          await (db.select(db.transactions)..where(
                (t) =>
                    t.batchId.equals(batch.id) &
                    t.origin.equalsValue(TransactionOrigin.manual),
              ))
              .getSingle();
      expect(added.recordStatus, RecordStatus.staging);
      expect(added.amountCents, -4500);
      await tester.scrollUntilVisible(
        find.text('Adicionados agora'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await unmountApp(tester);
    });
  });

  group('Etapa 5 Confirmar', () {
    testWidgets('resumo, ajuste de valor e status do mês depois', (
      tester,
    ) async {
      await reachStep(tester, 5);
      expect(find.text('2 novos'), findsOneWidget);
      expect(find.text('2 unidos com lançamentos seus'), findsOneWidget);
      expect(find.text('1 ajuste de valor'), findsOneWidget);
      expect(find.text(r'+ R$ 8,00'), findsOneWidget);
      expect(find.text('1 sem categoria vão para “Outros”'), findsOneWidget);
      expect(find.text('Setembro completo'), findsOneWidget);
      expect(find.text('Outubro: em andamento'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('"Confirmar e fechar período" confirma e abre o Início', (
      tester,
    ) async {
      await reachStep(tester, 5);
      await tester.tap(find.text('Confirmar e fechar período'));
      await settle(tester);
      expect(
        (await db.select(db.importBatches).getSingle()).status,
        BatchStatus.confirmed,
      );
      expect(
        (await (db.select(
          db.transactions,
        )..where((t) => t.id.equals('bar'))).getSingle()).reconciliationStatus,
        ReconciliationStatus.reconciled,
      );
      expect(find.text('Continuar recebimento'), findsNothing);
      expect(find.text('Outubro 2026'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('"Voltar e ajustar" volta para a Etapa 4', (tester) async {
      await reachStep(tester, 5);
      await tester.tap(find.text('Voltar e ajustar'));
      await settle(tester);
      expect(find.text('Esqueceu algo? Adicionar lançamento'), findsOneWidget);
      await unmountApp(tester);
    });
  });
}
