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
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/import_batches/presentation/not_found_section.dart';
import 'package:vilanance/import_batches/presentation/pair_tiles.dart';
import 'package:vilanance/import_batches/presentation/review_tile.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/shell/router.dart';

import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';
import '../support/type_amount.dart';

final today = DateTime.utc(2026, 10, 30, 12);

/// F01/F02/F03/F05: fatura de 26/09 a 20/10.
final reconcileFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-12,PAG*BARDOZE,88.00',
  '2026-10-20,Uber *Trip,25.00',
]);

final reviewFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-08,Padaria Sao Jose,18.40',
  '2026-10-12,PAG*BARDOZE,88.00',
]);

const confirmLabel = 'Confirmar e fechar período';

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

  Future<void> seed(Map<String, (String, int, int)> manuals) async {
    db = openTestDatabase();
    cat = await CategoriesRepository(db).systemIds();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 1),
    );
    for (final MapEntry(:key, :value) in manuals.entries) {
      await manual(key, value.$1, value.$2, value.$3);
    }
  }

  /// Abre o recebimento e escolhe o arquivo: cai direto no resultado.
  Future<void> reachResult(WidgetTester tester, StatementFile file) async {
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

  /// Rola a tela até [text] ficar inteiro: tocar num item cortado acerta o
  /// rodapé "Confirmar".
  Future<void> seeFinder(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(finder);
    await settle(tester);
  }

  Future<void> see(WidgetTester tester, String text) =>
      seeFinder(tester, find.text(text));

  Finder reviewTile(String text) =>
      find.descendant(of: find.byType(ReviewTile), matching: find.text(text));

  Future<void> openDetails(WidgetTester tester) async {
    await see(tester, 'Ver todos os 4 lançamentos');
    await tester.tap(find.textContaining('Ver todos os'));
    await settle(tester);
  }

  Future<TransactionRow?> row(String id) => (db.select(
    db.transactions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<TransactionRow> importedPairedWith(String manualId) => (db.select(
    db.transactions,
  )..where((t) => t.reconciledWithId.equals(manualId))).getSingle();

  Future<TransactionRow> imported(String original) => (db.select(
    db.transactions,
  )..where((t) => t.originalDescription.equals(original))).getSingle();

  group('Conciliação (R11)', () {
    setUp(
      () => seed({
        'cinema': ('Cinema', 3750, 4),
        'bar': ('Bar do Zé', 8000, 12),
        'online': ('Compra online', 15000, 10),
        'tenis': ('Tênis', 30000, 28),
      }),
    );

    testWidgets('o que pede decisão vem primeiro; o resto, recolhido', (
      tester,
    ) async {
      await reachResult(tester, reconcileFile);
      expect(find.text('4 lançamentos'), findsOneWidget);
      expect(find.text('2 unidos aos seus'), findsOneWidget);
      expect(
        find.text('1 lançamento depois de 20/10 aguarda a próxima fatura'),
        findsOneWidget,
      );
      expect(find.text('Precisam de confirmação'), findsOneWidget);
      expect(find.text(r'+ R$ 8,00'), findsOneWidget);
      await see(tester, 'Não encontrados na fatura');
      await see(tester, 'Compra online');
      expect(find.text('Não lançados · 1'), findsNothing);
      expect(find.text('Unidos automaticamente · 1'), findsNothing);
      expect(find.textContaining('Você não tinha lançado'), findsNothing);

      await openDetails(tester);
      await see(tester, 'Não lançados · 1');
      await see(
        tester,
        'Você não tinha lançado este gasto de Restaurantes e Delivery',
      );
      await see(tester, 'Unidos automaticamente · 1');
      await unmountApp(tester);
    });

    testWidgets('R11.3 "São gastos diferentes" grava e sobrevive a sair', (
      tester,
    ) async {
      await reachResult(tester, reconcileFile);
      await tester.tap(find.text('São gastos diferentes'));
      await settle(tester);
      expect((await importedPairedWith('bar')).pairDeclined, isTrue);

      await tester.tap(find.byTooltip('Sair'));
      await settle(tester);
      await see(tester, 'Continuar recebimento');
      await tester.tap(find.text('Continuar recebimento'));
      await settle(tester);
      expect((await importedPairedWith('bar')).pairDeclined, isTrue);
      final segmented = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(segmented.selected, {true});
      await unmountApp(tester);
    });

    testWidgets('F05 "Excluir" apaga o manual não encontrado', (tester) async {
      await reachResult(tester, reconcileFile);
      await see(tester, 'Excluir');
      await tester.tap(find.text('Excluir'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
      await settle(tester);
      expect(await row('online'), isNull);
      expect(find.text('Não encontrados na fatura'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('R11.8 "Mudar conta" tira o manual da conciliação', (
      tester,
    ) async {
      final other = await AccountsRepository(db).create(
        name: 'BB Cartão',
        institution: Institution.bancoDoBrasil,
        kind: AccountKind.creditCard,
      );
      await reachResult(tester, reconcileFile);
      await see(tester, 'Mudar conta');
      await tester.tap(find.text('Mudar conta'));
      await settle(tester);
      await tester.tap(find.text('BB Cartão'));
      await settle(tester);
      expect((await row('online'))!.accountId, other);
      expect(find.text('Compra online'), findsNothing);
      await unmountApp(tester);
    });

    for (final (tapped, expected) in [
      (true, ReconciliationStatus.awaiting),
      (false, ReconciliationStatus.notFound),
    ]) {
      testWidgets('R11.8 ao confirmar, ${tapped ? 'com' : 'sem'} "Manter" o '
          'manual fica ${expected.name}', (tester) async {
        await reachResult(tester, reconcileFile);
        if (tapped) {
          await see(tester, 'Manter');
          await tester.tap(find.text('Manter'));
          await settle(tester);
        }
        await tester.tap(find.text(confirmLabel));
        await settle(tester);

        expect((await row('online'))!.reconciliationStatus, expected);
        await unmountApp(tester);
      });
    }

    testWidgets('R4.8 "Manter" sobrevive a sair e continuar', (tester) async {
      await reachResult(tester, reconcileFile);
      await see(tester, 'Manter');
      await tester.tap(find.text('Manter'));
      await settle(tester);
      await tester.tap(find.byTooltip('Sair'));
      await settle(tester);
      await see(tester, 'Continuar recebimento');
      await tester.tap(find.text('Continuar recebimento'));
      await settle(tester);

      await see(tester, 'Mantido: continua contando');
      expect(find.text('Manter'), findsNothing);
      await tester.tap(find.text(confirmLabel));
      await settle(tester);
      expect(
        (await row('online'))!.reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
      await unmountApp(tester);
    });

    testWidgets('R11.8 desfazer o "Manter" devolve as ações e a pendência', (
      tester,
    ) async {
      await reachResult(tester, reconcileFile);
      await see(tester, 'Manter');
      await tester.tap(find.text('Manter'));
      await settle(tester);
      final undo = find.widgetWithIcon(IconButton, Icons.undo_rounded);
      expect(tester.getSize(undo).height, greaterThanOrEqualTo(48));
      await tester.tap(undo);
      await settle(tester);

      expect(find.text('Mantido: continua contando'), findsNothing);
      expect(find.text('Vincular'), findsOneWidget);
      await tester.tap(find.text(confirmLabel));
      await settle(tester);
      expect(
        (await row('online'))!.reconciliationStatus,
        ReconciliationStatus.notFound,
      );
      await unmountApp(tester);
    });

    testWidgets('"Manter" antes de confirmar não muda o banco', (tester) async {
      await reachResult(tester, reconcileFile);
      await see(tester, 'Manter');
      await tester.tap(find.text('Manter'));
      await settle(tester);
      expect(find.text('Mantido: continua contando'), findsOneWidget);
      expect(
        (await row('online'))!.reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
      await unmountApp(tester);
    });

    testWidgets('R11.8 "Mantido" continua depois de rolar a tela', (
      tester,
    ) async {
      await reachResult(tester, reconcileFile);
      await see(tester, 'Manter');
      await tester.tap(find.text('Manter'));
      await openDetails(tester);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      position.jumpTo(position.maxScrollExtent);
      await settle(tester);
      position.jumpTo(0);
      await settle(tester);

      await see(tester, 'Mantido: continua contando');
      expect(find.text('Manter'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('R11.10 "Separar" um par automático', (tester) async {
      await reachResult(tester, reconcileFile);
      await openDetails(tester);
      await see(tester, 'Unidos automaticamente · 1');
      await see(tester, 'Separar');
      await tester.tap(find.text('Separar'));
      await settle(tester);
      expect((await importedPairedWith('cinema')).pairDeclined, isTrue);
      expect(find.text('Ocultar detalhes'), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('T05 detalhes abertos e vínculos na tela real', () {
    setUp(
      () => seed({
        'cinema': ('Cinema', 3750, 4),
        'bar': ('Bar do Zé', 8000, 12),
        'online': ('Compra online', 15000, 10),
        'presente': ('Presente', 90000, 15),
      }),
    );

    Future<void> link(
      WidgetTester tester,
      String manualName,
      String bank,
    ) async {
      await see(tester, manualName);
      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text(manualName),
            matching: find.byType(NotFoundTile),
          ),
          matching: find.text('Vincular'),
        ),
      );
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text((await imported(bank)).cleanDescription),
        ),
      );
      await settle(tester);
    }

    Future<List<TransactionRow>> pairedWith(String manualId) => (db.select(
      db.transactions,
    )..where((t) => t.reconciledWithId.equals(manualId))).get();

    testWidgets('R11.13 vincular mostra o par com a diferença fora dos '
        'detalhes e desfazer devolve o manual', (tester) async {
      await reachResult(tester, reconcileFile);
      expect(find.text('Vinculados por você'), findsNothing);
      await link(tester, 'Compra online', 'Uber *Trip');

      await see(tester, 'Vinculados por você');
      expect(find.text('Ocultar detalhes'), findsNothing);
      expect(find.text('Lançado R\$ 150,00 em 10/10'), findsOneWidget);
      expect(find.text('− R\$ 125,00'), findsOneWidget);
      expect(find.text('Compra online'), findsOneWidget);
      expect((await importedPairedWith('online')).pairKind, PairKind.linked);

      await see(tester, 'Desfazer vínculo');
      await tester.tap(find.text('Desfazer vínculo'));
      await settle(tester);

      expect(find.text('Vinculados por você'), findsNothing);
      expect(find.text('Desfazer vínculo'), findsNothing);
      await see(tester, 'Compra online');
      expect(await pairedWith('online'), isEmpty);
      expect(
        (await row('online'))!.reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
      await unmountApp(tester);
    });

    testWidgets('T05 vincular com os detalhes abertos não os fecha', (
      tester,
    ) async {
      await reachResult(tester, reconcileFile);
      tester.view.physicalSize = const Size(400 * 3, 3000 * 3);
      await settle(tester);
      await openDetails(tester);
      expect(find.text('Ocultar detalhes'), findsOneWidget);

      await link(tester, 'Compra online', 'Uber *Trip');

      await see(tester, 'Vinculados por você');
      await see(tester, 'Ocultar detalhes');
      await see(tester, 'Detalhes da leitura');
      await unmountApp(tester);
    });

    testWidgets('R11.13 com dois vínculos, desfaz o primeiro e depois o '
        'segundo', (tester) async {
      await reachResult(tester, reconcileFile);
      await link(tester, 'Compra online', 'Uber *Trip');
      await link(tester, 'Presente', 'Ifd*Ifood');

      await see(tester, 'Vinculados por você');
      expect(find.text('Desfazer vínculo'), findsNWidgets(2));
      expect((await importedPairedWith('online')).pairKind, PairKind.linked);
      expect((await importedPairedWith('presente')).pairKind, PairKind.linked);

      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('Compra online'),
            matching: find.byType(LinkedPairCard),
          ),
          matching: find.text('Desfazer vínculo'),
        ),
      );
      await settle(tester);
      expect(find.text('Desfazer vínculo'), findsOneWidget);
      expect(await pairedWith('online'), isEmpty);
      expect(await pairedWith('presente'), hasLength(1));

      await tester.tap(find.text('Desfazer vínculo'));
      await settle(tester);
      expect(find.text('Desfazer vínculo'), findsNothing);
      expect(find.text('Vinculados por você'), findsNothing);
      expect(await pairedWith('presente'), isEmpty);
      await unmountApp(tester);
    });
  });

  group('Novos, resumo e confirmação', () {
    setUp(
      () =>
          seed({'cinema': ('Cinema', 3750, 4), 'bar': ('Bar do Zé', 8000, 12)}),
    );

    testWidgets(
      'só os novos sem categoria pedem atenção; o resto fica recolhido',
      (tester) async {
        await reachResult(tester, reviewFile);
        expect(find.text('Novos para conferir'), findsOneWidget);
        expect(find.text('Padaria Sao Jose'), findsOneWidget);
        expect(find.text('iFood'), findsNothing);

        expect(find.text('Novos sem pendência · 1'), findsNothing);

        await openDetails(tester);
        await see(tester, 'Novos sem pendência · 1');
        await seeFinder(tester, reviewTile('iFood'));
        await unmountApp(tester);
      },
    );

    testWidgets('R5.4 desmarcar tira o item do lote', (tester) async {
      await reachResult(tester, reviewFile);
      await openDetails(tester);
      await seeFinder(tester, reviewTile('iFood'));
      await tester.tap(find.byType(Checkbox).last);
      await settle(tester);
      expect((await imported('Ifd*Ifood')).includedInBatch, isFalse);
      await unmountApp(tester);
    });

    testWidgets('T05 uma decisão com os detalhes abertos não os fecha nem '
        'perde a rolagem', (tester) async {
      await reachResult(tester, reviewFile);
      await openDetails(tester);
      await seeFinder(tester, reviewTile('iFood'));
      double offset() => tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(0));

      await tester.tap(find.byType(Checkbox).last);
      await settle(tester);

      expect((await imported('Ifd*Ifood')).includedInBatch, isFalse);
      expect(find.text('Ocultar detalhes'), findsOneWidget);
      expect(reviewTile('iFood'), findsOneWidget);
      expect(offset(), before);
      await unmountApp(tester);
    });

    testWidgets('T05 rolar até o topo e voltar não fecha os detalhes', (
      tester,
    ) async {
      await reachResult(tester, reconcileFile);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(400 * 3, 420 * 3);
      await settle(tester);
      await openDetails(tester);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      position.jumpTo(0);
      await settle(tester);
      expect(find.text('Ocultar detalhes', skipOffstage: false), findsNothing);

      await see(tester, 'Ocultar detalhes');
      await unmountApp(tester);
    });

    testWidgets('R7.2 categorizar um item novo', (tester) async {
      await reachResult(tester, reviewFile);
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
      await reachResult(tester, reviewFile);
      expect(find.text('Esqueceu algo? Adicionar lançamento'), findsNothing);
      await openDetails(tester);
      await see(tester, 'Esqueceu algo? Adicionar lançamento');
      await tester.tap(find.text('Esqueceu algo? Adicionar lançamento'));
      await settle(tester);
      await typeAmount(tester, '4500');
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
      await see(tester, 'Adicionados agora');
      expect(find.text('Ocultar detalhes'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('resumo ao confirmar: ajuste de valor e status do mês', (
      tester,
    ) async {
      await reachResult(tester, reviewFile);
      expect(find.text('4 lançamentos'), findsOneWidget);
      expect(find.text('2 unidos aos seus'), findsOneWidget);
      expect(find.text('1 ajuste de valor'), findsNothing);
      await openDetails(tester);
      await see(tester, '1 ajuste de valor');
      expect(find.text(r'+ R$ 8,00'), findsWidgets);
      await see(tester, '1 sem categoria vão para “Outros”');
      await see(tester, 'Setembro completo');
      await see(tester, 'Outubro: em andamento');
      await unmountApp(tester);
    });

    testWidgets('o resumo acompanha as decisões: descartar muda a contagem', (
      tester,
    ) async {
      await reachResult(tester, reviewFile);
      await openDetails(tester);
      await seeFinder(tester, reviewTile('iFood'));
      await tester.tap(find.byType(Checkbox).last);
      await settle(tester);
      await see(tester, '1 descartado');
      await unmountApp(tester);
    });

    testWidgets('"Confirmar e fechar período" confirma e abre o Início', (
      tester,
    ) async {
      await reachResult(tester, reviewFile);
      await tester.tap(find.text(confirmLabel));
      await settle(tester);
      expect(
        (await db.select(db.importBatches).getSingle()).status,
        BatchStatus.confirmed,
      );
      expect(
        (await row('bar'))!.reconciliationStatus,
        ReconciliationStatus.reconciled,
      );
      expect(find.text('Continuar recebimento'), findsNothing);
      expect(find.text('Outubro'), findsOneWidget);
      await unmountApp(tester);
    });
  });
}
