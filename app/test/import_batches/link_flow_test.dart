import 'dart:async';

import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/import_batches/application/batch_confirmation_service.dart';
import 'package:vilanance/import_batches/application/batch_history_service.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';
import 'package:vilanance/transactions/application/transactions_service.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/fake_statement_files.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 30, 12);
final october = YearMonth(2026, 10);

final linkFile = cardCsv([
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-12,PAG*BARDOZE,88.00',
  '2026-10-18,Loja Distante,210.00',
  '2026-10-20,Uber *Trip,25.00',
]);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late ReceiveService receive;
  late BatchReconciliationService reconciliation;
  late BatchConfirmationService confirmation;
  late BatchHistoryService history;
  late TransactionsRepository transactions;
  late Map<SystemCategory, String> categories;
  late String card;
  late String cinema;
  late String bar;
  late String online;
  late String sneakers;

  Future<String> launch(
    int cents,
    DateTime date, {
    SystemCategory category = SystemCategory.leisure,
    String? description,
    String? account,
    int installments = 1,
    String? batchId,
  }) async {
    final saved =
        await container
                .read(manualEntryServiceProvider)
                .save(
                  ManualEntryDraft(
                    amountCents: cents,
                    categoryId: categories[category],
                    accountId: account ?? card,
                    date: date,
                    description: description,
                    installments: installments,
                    batchId: batchId,
                  ),
                )
            as ManualEntrySaved;
    return saved.ids.first;
  }

  Future<String> reconciled(StatementFile file) async {
    final batchId = (await receive.start(file) as ReceiveStarted).batchId;
    await reconciliation.ensureReconciled(batchId);
    return batchId;
  }

  Future<int> octoberSpent() async =>
      summarizeMonth(october, await transactions.ledgerFor(october)).spentCents;

  Future<TransactionRow> row(String id) async => (await transactions.byId(id))!;

  Future<String> imported(String batchId, String description) async =>
      (await transactions.byBatch(
        batchId,
      )).singleWhere((r) => r.originalDescription == description).id;

  Future<void> linkIt(String batchId, String importedId, String manualId) =>
      reconciliation.link(
        batchId: batchId,
        importedId: importedId,
        manualId: manualId,
      );

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    receive = container.read(receiveServiceProvider);
    reconciliation = container.read(batchReconciliationServiceProvider);
    confirmation = container.read(batchConfirmationServiceProvider);
    history = container.read(batchHistoryServiceProvider);
    transactions = TransactionsRepository(db);
    categories = await CategoriesRepository(db).systemIds();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      now: DateTime.utc(2026, 1, 1),
    );
    cinema = await launch(3750, DateTime.utc(2026, 10, 4));
    bar = await launch(
      8000,
      DateTime.utc(2026, 10, 12),
      description: 'Bar do Zé',
    );
    online = await launch(
      15000,
      DateTime.utc(2026, 10, 10),
      category: SystemCategory.shopping,
      description: 'Compra online',
    );
    sneakers = await launch(
      30000,
      DateTime.utc(2026, 10, 28),
      category: SystemCategory.shopping,
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('vincular e confirmar', () {
    late String batchId;
    late String shop;
    late int before;

    setUp(() async {
      before = await octoberSpent();
      batchId = await reconciled(linkFile);
      shop = await imported(batchId, 'Loja Distante');
    });

    test('R11.13 o vínculo distante vira par do tipo vinculado', () async {
      expect((await reconciliation.read(batchId)).notFound.single.id, online);
      await linkIt(batchId, shop, online);

      final staged = await reconciliation.read(batchId);
      final pair = staged.linked.single;
      expect(pair.manual.id, online);
      expect(pair.imported.id, shop);
      expect(pair.pair.kind, PairKind.linked);
      expect(pair.pair.dayDifference, 8);
      expect(pair.pair.spendDifferenceCents, 6000);
      expect(staged.notFound, isEmpty);
      expect(staged.notFoundOnConfirm, isEmpty);
      expect(staged.accepted.map((p) => p.imported.id), contains(shop));
      expect(staged.unpairedImported.map((r) => r.id), isNot(contains(shop)));
      final stored = await row(shop);
      expect(stored.reconciledWithId, online);
      expect(stored.pairKind, PairKind.linked);
      expect(stored.pairDeclined, isFalse);
    });

    test('R4.3 o vínculo em staging não mexe nas somas', () async {
      await linkIt(batchId, shop, online);
      expect(await octoberSpent(), before);
      expect(
        (await row(online)).reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
    });

    test('R11.6 confirmar conta uma vez só e desfazer restaura o manual '
        '(R11.11)', () async {
      await linkIt(batchId, shop, online);
      final summary = await confirmation.summary(batchId);
      expect(summary.mergedCount, 3);
      expect(summary.adjustments.totalCents, 800 + 6000);

      await confirmation.confirm(batchId);
      expect(await octoberSpent(), 3750 + 8800 + 21000 + 2500 + 30000);
      final manual = await row(online);
      expect(manual.reconciliationStatus, ReconciliationStatus.reconciled);
      expect(manual.reconciledWithId, shop);
      expect(manual.pairKind, PairKind.linked);
      final merged = await row(shop);
      expect(merged.amountCents, -21000);
      expect(merged.cleanDescription, 'Compra online');
      expect(merged.categoryId, categories[SystemCategory.shopping]);
      expect(merged.reconciledWithId, online);
      expect(merged.pairKind, PairKind.linked);
      expect(merged.recordStatus, RecordStatus.confirmed);

      await history.undo(batchId);
      expect(await transactions.byId(shop), isNull);
      final restored = await row(online);
      expect(restored.reconciliationStatus, ReconciliationStatus.awaiting);
      expect(restored.reconciledWithId, isNull);
      expect(await octoberSpent(), before);
    });

    test('R7.5 o vínculo não cria regra', () async {
      await linkIt(batchId, shop, online);
      final summary = await confirmation.summary(batchId);
      expect(
        summary.newRules.map((r) => r.pattern),
        isNot(contains(normalizeDescription('Loja Distante'))),
      );
      await confirmation.confirm(batchId);
      final rules = await db.select(db.merchantRules).get();
      expect(rules, isNotEmpty);
      expect(
        rules.map((r) => r.pattern),
        isNot(contains(normalizeDescription('Loja Distante'))),
      );
    });

    test('R5.4 desmarcar o importado vinculado devolve o manual', () async {
      await linkIt(batchId, shop, online);
      await reconciliation.setIncluded(shop, included: false);
      expect((await reconciliation.read(batchId)).notFound.single.id, online);

      await confirmation.confirm(batchId);
      expect(await transactions.byId(shop), isNull);
      expect(
        (await row(online)).reconciliationStatus,
        ReconciliationStatus.notFound,
      );
      expect(await octoberSpent(), 3750 + 8800 + 15000 + 2500 + 30000);
    });

    test('R11.6 excluir o manual vinculado deixa só o importado', () async {
      await linkIt(batchId, shop, online);
      await container.read(transactionsServiceProvider).delete({online});

      await confirmation.confirm(batchId);
      expect((await row(shop)).reconciledWithId, isNull);
      expect(await octoberSpent(), 3750 + 8800 + 21000 + 2500 + 30000);
    });

    test('R11.8 mudar a conta do manual vinculado separa os dois', () async {
      final other = await AccountsRepository(db).create(
        name: 'Outro cartão',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        now: DateTime.utc(2026, 1, 1),
      );
      await linkIt(batchId, shop, online);
      await container
          .read(transactionsServiceProvider)
          .editManual(online, accountId: other);

      await confirmation.confirm(batchId);
      expect((await row(shop)).reconciledWithId, isNull);
      expect(
        (await row(online)).reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
      expect(await octoberSpent(), 3750 + 8800 + 21000 + 15000 + 2500 + 30000);
    });

    test('R4.4 descartar o lote não toca no manual vinculado', () async {
      final original = await row(online);
      await linkIt(batchId, shop, online);
      await receive.discard(batchId);
      expect(await row(online), original);
      expect(await octoberSpent(), before);
    });

    test('R4.8 o vínculo sobrevive a reabrir o lote', () async {
      await linkIt(batchId, shop, online);
      await reconciliation.ensureReconciled(batchId);
      final staged = await reconciliation.read(batchId);
      expect(staged.linked.single.imported.id, shop);
      expect(staged.notFound, isEmpty);
    });

    test('R4.8 o vínculo sobrevive a um novo emit do watch', () async {
      await linkIt(batchId, shop, online);
      final batch = await db.select(db.importBatches).getSingle();
      final emits = StreamIterator(reconciliation.watch(batch));
      expect(await emits.moveNext(), isTrue);
      expect(emits.current.linked.single.imported.id, shop);

      await reconciliation.setIncluded(
        await imported(batchId, 'Uber *Trip'),
        included: false,
      );
      expect(await emits.moveNext(), isTrue);
      expect(emits.current.linked.single.manual.id, online);
      expect(emits.current.notFound, isEmpty);
      await emits.cancel();
    });

    test(
      'R11.10 desfazer vínculo devolve o manual a Não encontrados',
      () async {
        await linkIt(batchId, shop, online);
        await reconciliation.unlink(shop);

        final staged = await reconciliation.read(batchId);
        expect(staged.linked, isEmpty);
        expect(staged.notFound.single.id, online);
        expect(staged.unpairedImported.map((r) => r.id), contains(shop));
        final stored = await row(shop);
        expect(stored.reconciledWithId, isNull);
        expect(stored.pairKind, isNull);
        expect(stored.pairDeclined, isFalse);
        await confirmation.confirm(batchId);
        expect(
          (await row(online)).reconciliationStatus,
          ReconciliationStatus.notFound,
        );
        expect(
          await octoberSpent(),
          3750 + 8800 + 21000 + 2500 + 15000 + 30000,
        );
      },
    );

    test('desfazer vínculo só vale para par vinculado', () async {
      final suggested = (await reconciliation.read(
        batchId,
      )).suggested.single.imported.id;
      await expectLater(reconciliation.unlink(suggested), throwsStateError);
      expect((await row(suggested)).reconciledWithId, bar);
      await expectLater(reconciliation.unlink(online), throwsStateError);
    });

    test('desfazer vínculo só vale com o lote em staging', () async {
      await linkIt(batchId, shop, online);
      await confirmation.confirm(batchId);
      await expectLater(reconciliation.unlink(shop), throwsStateError);
      expect((await row(shop)).pairKind, PairKind.linked);
    });

    test('R11.1 trocar a conta desfaz o vínculo', () async {
      await linkIt(batchId, shop, online);
      final other = await AccountsRepository(db).create(
        name: 'BB Cartão',
        institution: Institution.bancoDoBrasil,
        kind: AccountKind.creditCard,
      );
      await receive.changeAccount(batchId, other);

      final stored = await row(shop);
      expect(stored.reconciledWithId, isNull);
      expect(stored.pairKind, isNull);
      expect(stored.pairDeclined, isFalse);
      expect(
        (await db.select(db.importBatches).getSingle()).reconciledAt,
        isNull,
      );
      await reconciliation.ensureReconciled(batchId);
      expect((await reconciliation.read(batchId)).linked, isEmpty);
      expect(
        (await row(online)).reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
    });
  });

  group('R11.5 parcelas', () {
    test('as parcelas irmãs saem das somas e voltam no desfazer', () async {
      final first = await launch(
        120000,
        DateTime.utc(2026, 10, 10),
        category: SystemCategory.shopping,
        installments: 10,
      );
      final group = (await row(first)).installmentGroupId!;
      final batchId = await reconciled(
        cardCsv(['2026-10-05,Padaria,10.00', '2026-10-19,Magalu,1200.00']),
      );
      final magalu = await imported(batchId, 'Magalu');

      await linkIt(batchId, magalu, first);
      final pair = (await reconciliation.read(batchId)).linked.single;
      expect(pair.pair.warning, PairWarning.launchedInInstallmentsCameLumpSum);
      await confirmation.confirm(batchId);

      final siblings = await transactions.byInstallmentGroup(group);
      expect(siblings, hasLength(10));
      expect(
        siblings.every(
          (r) => r.reconciliationStatus == ReconciliationStatus.reconciled,
        ),
        isTrue,
      );
      final november = YearMonth(2026, 11);
      expect(
        summarizeMonth(
          november,
          await transactions.ledgerFor(november),
        ).spentCents,
        0,
      );
      expect(await octoberSpent(), 3750 + 8000 + 15000 + 30000 + 1000 + 120000);

      await history.undo(batchId);
      expect(
        (await transactions.byInstallmentGroup(group)).every(
          (r) => r.reconciliationStatus == ReconciliationStatus.awaiting,
        ),
        isTrue,
      );
    });
  });

  group('vincular sobre par existente', () {
    late String batchId;
    late String barFile;
    late String uber;

    setUp(() async {
      batchId = await reconciled(linkFile);
      barFile = await imported(batchId, 'PAG*BARDOZE');
      uber = await imported(batchId, 'Uber *Trip');
    });

    test('R11.13 vincular o mesmo par recusado o torna vinculado', () async {
      await reconciliation.setPairDeclined(barFile, declined: true);
      await linkIt(batchId, barFile, bar);

      final staged = await reconciliation.read(batchId);
      expect(staged.suggested, isEmpty);
      expect(staged.linked.single.imported.id, barFile);
      expect(staged.linked.single.declined, isFalse);
      final stored = await row(barFile);
      expect(stored.pairKind, PairKind.linked);
      expect(stored.pairDeclined, isFalse);

      await confirmation.confirm(batchId);
      expect(await octoberSpent(), 3750 + 8800 + 21000 + 2500 + 15000 + 30000);
      expect(
        (await row(bar)).reconciliationStatus,
        ReconciliationStatus.reconciled,
      );
    });

    test('R11.13 o ponteiro antigo de outro importado é limpo', () async {
      await reconciliation.setPairDeclined(barFile, declined: true);
      await linkIt(batchId, uber, bar);

      final staged = await reconciliation.read(batchId);
      expect(staged.linked.single.imported.id, uber);
      expect(staged.linked.single.manual.id, bar);
      final old = await row(barFile);
      expect(old.reconciledWithId, isNull);
      expect(old.pairKind, isNull);
      expect(old.pairDeclined, isFalse);
    });

    test(
      'R11.13 o ponteiro de um importado desmarcado também é limpo',
      () async {
        await reconciliation.setIncluded(barFile, included: false);
        await linkIt(batchId, uber, bar);
        expect((await row(barFile)).reconciledWithId, isNull);

        await reconciliation.setIncluded(barFile, included: true);
        final staged = await reconciliation.read(batchId);
        expect(staged.linked.single.imported.id, uber);
        expect(staged.suggested, isEmpty);
      },
    );
  });

  group('candidatos (R11.13)', () {
    late String batchId;

    setUp(() async {
      batchId = await reconciled(linkFile);
    });

    Future<List<String>> candidatesOf(String manualId) async {
      final staged = await reconciliation.read(batchId);
      return [
        for (final c in staged.linkCandidatesFor(await row(manualId)))
          c.imported.originalDescription ?? '',
      ];
    }

    test('os mais próximos primeiro, sem quem já tem par', () async {
      expect(await candidatesOf(online), ['Loja Distante', 'Uber *Trip']);
    });

    test('importado desmarcado e par recusado mudam a lista', () async {
      await reconciliation.setIncluded(
        await imported(batchId, 'Uber *Trip'),
        included: false,
      );
      await reconciliation.setPairDeclined(
        await imported(batchId, 'PAG*BARDOZE'),
        declined: true,
      );
      expect(await candidatesOf(online), ['PAG*BARDOZE', 'Loja Distante']);
    });

    test('quem não está em Não encontrados não tem candidatos', () async {
      expect(await candidatesOf(cinema), isEmpty);
      expect(await candidatesOf(bar), isEmpty);
      expect(await candidatesOf(sneakers), isEmpty);
    });

    test('um manual já vinculado não tem candidatos', () async {
      await linkIt(batchId, await imported(batchId, 'Uber *Trip'), online);
      expect(await candidatesOf(online), isEmpty);
    });
  });

  group('recusas do link', () {
    late String batchId;
    late String uber;

    setUp(() async {
      batchId = await reconciled(linkFile);
      uber = await imported(batchId, 'Uber *Trip');
    });

    Future<void> expectUntouched() async {
      final staged = await reconciliation.read(batchId);
      expect(staged.linked, isEmpty);
      expect((await row(uber)).pairKind, isNull);
    }

    test('lote ainda não conciliado', () async {
      await receive.discard(batchId);
      final fresh = (await receive.start(linkFile) as ReceiveStarted).batchId;
      final target = await imported(fresh, 'Uber *Trip');
      await expectLater(linkIt(fresh, target, online), throwsStateError);
      expect((await row(target)).pairKind, isNull);
    });

    test('lote já confirmado', () async {
      await confirmation.confirm(batchId);
      await expectLater(linkIt(batchId, uber, online), throwsStateError);
      expect((await row(uber)).pairKind, isNull);
    });

    test('importado desmarcado', () async {
      await reconciliation.setIncluded(uber, included: false);
      await expectLater(linkIt(batchId, uber, online), throwsStateError);
      await expectUntouched();
    });

    test('importado com par aceito', () async {
      final taken = await imported(batchId, 'Cinemark Iguatemi');
      await expectLater(linkIt(batchId, taken, online), throwsStateError);
      expect((await row(taken)).reconciledWithId, cinema);
      expect((await row(taken)).pairKind, PairKind.automatic);
    });

    test('um lançamento manual no lugar do importado', () async {
      await expectLater(linkIt(batchId, bar, online), throwsStateError);
      await expectUntouched();
    });

    test('manual com par aceito', () async {
      await expectLater(linkIt(batchId, uber, cinema), throwsStateError);
      await expectLater(linkIt(batchId, uber, bar), throwsStateError);
      await expectUntouched();
    });

    test('manual que ainda aguarda a próxima fatura', () async {
      await expectLater(linkIt(batchId, uber, sneakers), throwsStateError);
      await expectUntouched();
    });

    test('manual de outra conta', () async {
      final other = await AccountsRepository(db).create(
        name: 'BB Cartão',
        institution: Institution.bancoDoBrasil,
        kind: AccountKind.creditCard,
      );
      final foreign = await launch(
        5000,
        DateTime.utc(2026, 10, 9),
        account: other,
      );
      await expectLater(linkIt(batchId, uber, foreign), throwsStateError);
      await expectUntouched();
    });

    test('manual que não está aberto', () async {
      final wallet = await AccountsRepository(db).wallet();
      final cash = await launch(
        5000,
        DateTime.utc(2026, 10, 9),
        account: wallet.id,
      );
      final added = await launch(
        5000,
        DateTime.utc(2026, 10, 9),
        batchId: batchId,
      );
      await expectLater(linkIt(batchId, uber, cash), throwsStateError);
      await expectLater(linkIt(batchId, uber, added), throwsStateError);
      await expectUntouched();
    });

    test('manual que não existe', () async {
      await expectLater(linkIt(batchId, uber, 'nao-existe'), throwsStateError);
      await expectUntouched();
    });
  });

  group('recusas com outro arquivo', () {
    late String previous;
    late String batchId;
    late String manual;

    setUp(() async {
      previous = await reconciled(cardCsv(['2026-10-14,Posto Shell,214.90']));
      await confirmation.confirm(previous);
      manual = await launch(7777, DateTime.utc(2026, 10, 8));
      batchId = await reconciled(
        cardCsv([
          '2026-10-02,Padaria,10.00',
          '2026-10-09,Estorno Loja,-30.00',
          '2026-10-14,Posto Shell,214.90',
        ]),
      );
    });

    test('"já existe" fica fora da lista e é recusado', () async {
      final repeated = await imported(batchId, 'Posto Shell');
      expect((await row(repeated)).duplicateFlag, DedupFlag.alreadyExists);
      await reconciliation.setIncluded(repeated, included: true);

      final staged = await reconciliation.read(batchId);
      final listed = staged
          .linkCandidatesFor(await row(manual))
          .map((c) => c.imported.id);
      expect(listed, isNot(contains(repeated)));
      await expectLater(linkIt(batchId, repeated, manual), throwsStateError);
      expect((await reconciliation.read(batchId)).linked, isEmpty);
    });

    test('importado de outro lote', () async {
      final foreign = await imported(previous, 'Posto Shell');
      await expectLater(linkIt(batchId, foreign, manual), throwsStateError);
      expect((await row(foreign)).reconciledWithId, isNull);
    });

    test('sinal diferente não forma par', () async {
      final refund = await imported(batchId, 'Estorno Loja');
      expect((await row(refund)).amountCents, greaterThan(0));
      await expectLater(linkIt(batchId, refund, manual), throwsStateError);
      final staged = await reconciliation.read(batchId);
      expect(
        staged.linkCandidatesFor(await row(manual)).map((c) => c.imported.id),
        isNot(contains(refund)),
      );
      expect((await row(refund)).pairKind, isNull);
    });

    test('vincular o que sobra é permitido', () async {
      final padaria = await imported(batchId, 'Padaria');
      await linkIt(batchId, padaria, manual);
      expect(
        (await reconciliation.read(batchId)).linked.single.manual.id,
        manual,
      );
    });
  });
}
