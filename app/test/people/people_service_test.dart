import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/people/application/people_providers.dart';
import 'package:vilanance/people/application/people_service.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';
import 'package:vilanance/transactions/application/transactions_service.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/share_fixtures.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 19, 12);
final october = YearMonth(2026, 10);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late PeopleService service;
  late TransactionsService transactions;
  late TransactionsRepository repo;
  late String wallet;
  late String card;
  late String restaurants;
  late String ana;
  late String bia;

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    service = container.read(peopleServiceProvider);
    transactions = container.read(transactionsServiceProvider);
    repo = TransactionsRepository(db);
    wallet = (await AccountsRepository(db).wallet()).id;
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      now: DateTime.utc(2026, 1, 1),
    );
    restaurants = (await CategoriesRepository(
      db,
    ).systemIds())[SystemCategory.restaurants]!;
    ana = (await service.createPerson('Ana')).id;
    bia = (await service.createPerson('Bia')).id;
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> purchase(
    String id,
    int cents, {
    String? account,
    int day = 5,
    String? description,
  }) => insertManualEntry(
    db,
    id: id,
    accountId: account ?? wallet,
    cents: cents,
    date: DateTime.utc(2026, 10, day),
    categoryId: restaurants,
    description: description,
  );

  Future<List<String>> installments({
    List<PersonShare> shares = const [],
    int total = 3,
    int cents = 9000,
  }) async {
    final saved =
        await container
                .read(manualEntryServiceProvider)
                .save(
                  ManualEntryDraft(
                    amountCents: cents,
                    categoryId: restaurants,
                    accountId: card,
                    date: DateTime.utc(2026, 10, 5),
                    installments: total,
                    shares: shares,
                  ),
                )
            as ManualEntrySaved;
    final rows = [for (final id in saved.ids) (await repo.byId(id))!]
      ..sort(
        (a, b) =>
            (a.installmentNumber ?? 0).compareTo(b.installmentNumber ?? 0),
      );
    return [for (final r in rows) r.id];
  }

  Future<List<bool>> oneOff(List<String> ids) async => [
    for (final id in ids) (await repo.byId(id))!.sharesOneOff,
  ];

  Future<T> load<T>(StreamProvider<T> provider) {
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
  }

  Future<ShareRefusal> refusal(Future<void> Function() action) async {
    try {
      await action();
    } on ShareRefusedException catch (e) {
      return e.reason;
    }
    fail('devia ter recusado');
  }

  group('R15.6 investimento não tem pessoa', () {
    test('R15.6 marcar pessoa num aporte é recusado', () async {
      await purchase('aporte', 9000);
      await transactions.changeCategory({'aporte'}, investmentCategoryId);

      expect(
        await refusal(
          () => service.assign('aporte', [PersonShare(ana, -9000)]),
        ),
        ShareRefusal.investment,
      );
      expect(await sharesByPerson(db, 'aporte'), isEmpty);
    });

    test('R15.6 ligar pessoa a um resgate é recusado', () async {
      await insertManualEntry(
        db,
        id: 'resgate',
        accountId: wallet,
        cents: 9000,
        income: true,
        date: DateTime.utc(2026, 10, 5),
        categoryId: investmentWithdrawalCategoryId,
      );

      expect(
        await refusal(() => service.linkPayment('resgate', ana)),
        ShareRefusal.investment,
      );
      expect(await sharesByPerson(db, 'resgate'), isEmpty);
    });

    test('R15.6 "esta e as próximas" pula a parcela em investimento', () async {
      final ids = await installments();
      await transactions.changeCategory({ids[1]}, investmentCategoryId);

      await service.assign(ids[0], [PersonShare(ana, -3000)], andNext: true);

      expect(await sharesByPerson(db, ids[1]), isEmpty);
      expect(await sharesByPerson(db, ids[2]), {ana: -3000});
    });

    test('R15.6 "+ Lançar" com partes em investimento não grava', () async {
      final save = container
          .read(manualEntryServiceProvider)
          .save(
            ManualEntryDraft(
              amountCents: 9000,
              categoryId: investmentCategoryId,
              accountId: card,
              date: DateTime.utc(2026, 10, 5),
              shares: [PersonShare(ana, 9000)],
            ),
          );

      await expectLater(save, throwsArgumentError);
      expect(await db.select(db.transactions).get(), isEmpty);
    });
  });

  group('R19.1 marcar de quem é a compra', () {
    test('R19.1 marcar inteira tira a compra do gasto do dono', () async {
      await purchase('jantar', 9000);
      await service.assign('jantar', [PersonShare(ana, -9000)]);

      expect(await sharesByPerson(db, 'jantar'), {ana: -9000});
      expect((await repo.byId('jantar'))!.othersCents, -9000);
      expect(await ownerSpent(db, october), 0);
      expect(await owedNow(db), {ana: 9000});
    });

    test('R19.2 dividir deixa o resto para o dono', () async {
      await purchase('jantar', 9000);
      await service.assign('jantar', [
        PersonShare(ana, -3000),
        PersonShare(bia, -2000),
      ]);

      expect(await ownerSpent(db, october), 4000);
      expect(await owedNow(db), {ana: 3000, bia: 2000});
    });

    test('R19.1 lista vazia desmarca', () async {
      await purchase('jantar', 9000);
      await service.assign('jantar', [PersonShare(ana, -9000)]);
      await service.assign('jantar', const []);

      expect(await sharesByPerson(db, 'jantar'), isEmpty);
      expect((await repo.byId('jantar'))!.othersCents, 0);
      expect(await ownerSpent(db, october), 9000);
      expect(await owedNow(db), isEmpty);
    });

    test('R19.1 soma maior que o valor é recusada', () async {
      await purchase('jantar', 9000);

      expect(
        await refusal(
          () => service.assign('jantar', [PersonShare(ana, -9100)]),
        ),
        ShareRefusal.invalidSplit,
      );
      expect(await sharesByPerson(db, 'jantar'), isEmpty);
    });
  });

  group('R19.3 o que não recebe partes', () {
    test('R19.3 transferência própria é recusada', () async {
      await purchase('pix', 5000);
      await (db.update(db.transactions)..where((t) => t.id.equals('pix')))
          .write(const TransactionsCompanion(ownTransfer: Value(true)));

      expect(
        await refusal(() => service.assign('pix', [PersonShare(ana, -5000)])),
        ShareRefusal.ownTransfer,
      );
    });

    test('R19.3 pagamento de fatura é recusado', () async {
      await insertManualEntry(
        db,
        id: 'fatura',
        accountId: wallet,
        cents: 5000,
        date: DateTime.utc(2026, 10, 5),
        type: TransactionType.billPayment,
      );

      expect(
        await refusal(
          () => service.assign('fatura', [PersonShare(ana, -5000)]),
        ),
        ShareRefusal.billPayment,
      );
    });

    test('R19.4 entrada não se divide, só se vincula', () async {
      await insertManualEntry(
        db,
        id: 'pix-ana',
        accountId: wallet,
        cents: 4000,
        date: DateTime.utc(2026, 10, 6),
        income: true,
      );

      expect(
        await refusal(
          () => service.assign('pix-ana', [PersonShare(ana, 4000)]),
        ),
        ShareRefusal.income,
      );
    });

    test('R19.3 manual conciliado é recusado', () async {
      await insertManualEntry(
        db,
        id: 'par',
        accountId: card,
        cents: 5000,
        date: DateTime.utc(2026, 10, 5),
        reconciliation: ReconciliationStatus.reconciled,
      );

      expect(
        await refusal(() => service.assign('par', [PersonShare(ana, -5000)])),
        ShareRefusal.reconciled,
      );
    });
  });

  group('R19.5 parcelas', () {
    test('R19.5 só esta não toca as seguintes', () async {
      final ids = await installments();
      await service.assign(ids[0], [PersonShare(ana, -3000)]);

      expect(await sharesByPerson(db, ids[0]), {ana: -3000});
      expect(await sharesByPerson(db, ids[1]), isEmpty);
      expect(await sharesByPerson(db, ids[2]), isEmpty);
    });

    test('R19.5 esta e as próximas leva a divisão às seguintes', () async {
      final ids = await installments();
      await service.assign(ids[1], [PersonShare(ana, -1500)], andNext: true);

      expect(await sharesByPerson(db, ids[0]), isEmpty);
      expect(await sharesByPerson(db, ids[1]), {ana: -1500});
      expect(await sharesByPerson(db, ids[2]), {ana: -1500});
    });

    test(
      'R19.5 só esta marca a parcela e esta e as próximas desmarca',
      () async {
        final ids = await installments();
        await service.assign(ids[1], [PersonShare(ana, -1500)]);
        expect(await oneOff(ids), [false, true, false]);

        await service.assign(ids[0], [PersonShare(ana, -1500)], andNext: true);
        expect(await oneOff(ids), [false, false, false]);

        await service.assign(ids[2], const []);
        await service.assign(ids[1], const []);
        expect(await oneOff(ids), [false, true, true]);
        await service.assign(ids[1], [PersonShare(ana, -1500)], andNext: true);
        expect(await oneOff(ids), [false, false, false]);
      },
    );

    test('R19.5 compra sem parcelas não guarda a marca de só esta', () async {
      await purchase('jantar', 9000);
      await service.assign('jantar', [PersonShare(ana, -3000)]);

      expect((await repo.byId('jantar'))!.sharesOneOff, isFalse);
    });

    test('R19.5 compra à vista em staging desmarcada não ganha a '
        'marca', () async {
      await insertManualEntry(
        db,
        id: 'jantar',
        accountId: wallet,
        cents: 9000,
        date: DateTime.utc(2026, 10, 5),
        status: RecordStatus.staging,
      );
      await service.assign('jantar', const []);

      expect((await repo.byId('jantar'))!.sharesOneOff, isFalse);
    });

    test('R19.5 desfazer devolve partes e marca de todas as linhas', () async {
      final ids = await installments();
      await service.assign(ids[1], [PersonShare(bia, -500)]);

      final result = await service.assign(ids[0], [
        PersonShare(ana, -1500),
      ], andNext: true);
      expect(await oneOff(ids), [false, false, false]);

      await service.undoAssign(result);

      expect(await sharesByPerson(db, ids[0]), isEmpty);
      expect(await sharesByPerson(db, ids[1]), {bia: -500});
      expect(await sharesByPerson(db, ids[2]), isEmpty);
      expect(await oneOff(ids), [false, true, false]);
      expect((await repo.byId(ids[0]))!.othersCents, 0);
      expect((await repo.byId(ids[1]))!.othersCents, -500);
    });

    test('R19.5 desfazer não mexe no que mudou depois', () async {
      final ids = await installments(total: 6, cents: 18000);
      final result = await service.assign(ids[0], [
        PersonShare(ana, -1500),
      ], andNext: true);
      await service.assign(ids[0], [PersonShare(bia, -1000)]);
      await service.assign(ids[1], [PersonShare(ana, -1500)]);
      await repo.update(
        ids[2],
        const TransactionsCompanion(amountCents: Value(-4000)),
      );
      await repo.updateReconciliation(
        ids[3],
        status: ReconciliationStatus.reconciled,
      );
      await transactions.delete({ids[4]});

      await service.undoAssign(result);

      expect(await sharesByPerson(db, ids[0]), {bia: -1000});
      expect(await sharesByPerson(db, ids[1]), {ana: -1500});
      expect(await sharesByPerson(db, ids[2]), {ana: -1500});
      expect(await sharesByPerson(db, ids[3]), {ana: -1500});
      expect(await sharesByPerson(db, ids[4]), isEmpty);
      expect(await sharesByPerson(db, ids[5]), isEmpty);
    });

    test('R19.5 o retrato da marcação não muda', () async {
      await purchase('jantar', 9000);
      final shares = [PersonShare(ana, -3000)];
      final result = await service.assign('jantar', shares);
      shares.clear();

      expect(result.entries.single.after, [PersonShare(ana, -3000)]);
      expect(result.entries.clear, throwsUnsupportedError);
      expect(result.entries.single.after.clear, throwsUnsupportedError);
      expect(result.entries.single.before.clear, throwsUnsupportedError);
    });

    test('R19.1 falha no meio das próximas não deixa nada gravado', () async {
      final ids = await installments();
      await db.customStatement(
        'CREATE TRIGGER boom BEFORE INSERT ON transaction_shares '
        "WHEN NEW.transaction_id = '${ids[2]}' "
        "BEGIN SELECT RAISE(ABORT, 'boom'); END",
      );

      await expectLater(
        service.assign(ids[0], [PersonShare(ana, -3000)], andNext: true),
        throwsA(anything),
      );

      expect(await db.select(db.transactionShares).get(), isEmpty);
      for (final id in ids) {
        expect((await repo.byId(id))!.othersCents, 0);
      }
    });
  });

  group('R9.13 excluir e desfazer', () {
    test('R9.13 desfazer a exclusão devolve a compra dividida', () async {
      await purchase('jantar', 9000);
      await service.assign('jantar', [
        PersonShare(ana, -3000),
        PersonShare(bia, -2000),
      ]);

      final deleted = await transactions.delete({'jantar'});
      expect(await db.select(db.transactionShares).get(), isEmpty);
      expect(await owedNow(db), isEmpty);

      await transactions.restore(deleted);
      expect(await sharesByPerson(db, 'jantar'), {ana: -3000, bia: -2000});
      expect((await repo.byId('jantar'))!.othersCents, -5000);
      expect(await owedNow(db), {ana: 3000, bia: 2000});
    });
  });

  group('R19.6 editar valor', () {
    test('R19.6 de R\$ 90 para R\$ 30 mantém a proporção', () async {
      await purchase('jantar', 9000);
      await service.assign('jantar', [PersonShare(ana, -3000)]);

      await transactions.editManual('jantar', amountCents: 3000);

      expect(await sharesByPerson(db, 'jantar'), {ana: -1000});
      expect((await repo.byId('jantar'))!.othersCents, -1000);
      expect(await ownerSpent(db, october), 2000);
      expect(await owedNow(db), {ana: 1000});
    });

    test('R19.6 arredonda para baixo e o resto fica com o dono', () async {
      await purchase('jantar', 9000);
      await service.assign('jantar', [PersonShare(ana, -3000)]);

      await transactions.editManual('jantar', amountCents: 1001);

      expect(await sharesByPerson(db, 'jantar'), {ana: -333});
      expect(await ownerSpent(db, october), 1001 - 333);
    });
  });

  group('R19.3 transferência própria', () {
    test('R19.3 marcar uma como própria remove as partes', () async {
      await purchase('pix', 5000);
      await service.assign('pix', [PersonShare(ana, -2000)]);

      await transactions.setOwnTransfer('pix', value: true);

      expect(await sharesByPerson(db, 'pix'), isEmpty);
      expect((await repo.byId('pix'))!.othersCents, 0);
      expect(await owedNow(db), isEmpty);
    });

    test('R19.3 marcar várias de uma vez remove as partes', () async {
      await purchase('a', 5000);
      await purchase('b', 6000, day: 6);
      await service.assign('a', [PersonShare(ana, -2000)]);
      await service.assign('b', [PersonShare(bia, -6000)]);

      await transactions.markOwnTransfer({'a', 'b'});

      expect(await db.select(db.transactionShares).get(), isEmpty);
      expect((await repo.byId('b'))!.othersCents, 0);
      expect(await owedNow(db), isEmpty);
    });
  });

  group('R19.4 recebimento', () {
    test('R19.4 abate a dívida e o que passa vira crédito', () async {
      await purchase('jantar', 9000);
      await service.assign('jantar', [PersonShare(ana, -9000)]);
      await insertManualEntry(
        db,
        id: 'pix-ana',
        accountId: wallet,
        cents: 4000,
        date: DateTime.utc(2026, 10, 8),
        income: true,
      );

      await service.linkPayment('pix-ana', ana);
      expect(await sharesByPerson(db, 'pix-ana'), {ana: 4000});
      expect(await owedNow(db), {ana: 5000});

      await insertManualEntry(
        db,
        id: 'pix-2',
        accountId: wallet,
        cents: 7000,
        date: DateTime.utc(2026, 10, 9),
        income: true,
      );
      await service.linkPayment('pix-2', ana);
      expect(await owedNow(db), {ana: -2000});

      await service.unlinkPayment('pix-2');
      expect(await owedNow(db), {ana: 5000});
    });

    test('R19.4 vincular compra como pagamento é recusado', () async {
      await purchase('jantar', 9000);

      expect(
        await refusal(() => service.linkPayment('jantar', ana)),
        ShareRefusal.notIncome,
      );
    });
  });

  group('R19.7 estorno', () {
    test(
      'R19.7 propõe as partes da última compra do estabelecimento',
      () async {
        await purchase('antiga', 8000, description: 'Pizzaria', day: 2);
        await purchase('recente', 6000, description: 'Pizzaria', day: 6);
        await service.assign('antiga', [PersonShare(ana, -8000)]);
        await service.assign('recente', [
          PersonShare(ana, -3000),
          PersonShare(bia, -1500),
        ]);
        await insertManualEntry(
          db,
          id: 'estorno',
          accountId: wallet,
          cents: 3000,
          date: DateTime.utc(2026, 10, 10),
          income: true,
          description: 'Pizzaria',
          type: TransactionType.refund,
        );

        expect(
          await service.suggestRefundShares('estorno'),
          unorderedEquals([PersonShare(ana, 1500), PersonShare(bia, 750)]),
        );
      },
    );

    Future<void> lot(String id) => db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: id,
            accountId: Value(wallet),
            fileName: '$id.csv',
            fileHash: id,
            format: 'nubankCardCsv',
            status: BatchStatus.staging,
            createdAt: today,
          ),
        );

    Future<void> staged(
      String id, {
      required String batchId,
      required int cents,
      bool included = true,
      TransactionType type = TransactionType.purchase,
    }) async {
      await insertManualEntry(
        db,
        id: id,
        accountId: wallet,
        cents: cents,
        date: DateTime.utc(2026, 10, 8),
        description: 'Pizzaria',
        type: type,
        income: type == TransactionType.refund,
        status: RecordStatus.staging,
      );
      await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          batchId: Value(batchId),
          includedInBatch: Value(included),
        ),
      );
    }

    Future<List<PersonShare>> suggestedFor({
      required String purchaseLot,
      bool included = true,
    }) async {
      await lot('lote');
      if (purchaseLot != 'lote') await lot(purchaseLot);
      await staged(
        'compra',
        batchId: purchaseLot,
        cents: 4000,
        included: included,
      );
      await service.assign('compra', [PersonShare(ana, -1000)]);
      await staged(
        'estorno',
        batchId: 'lote',
        cents: 2000,
        type: TransactionType.refund,
      );
      return service.suggestRefundShares('estorno');
    }

    test('R19.7 a compra do próprio lote serve de base', () async {
      expect(await suggestedFor(purchaseLot: 'lote'), [PersonShare(ana, 500)]);
    });

    test('R19.7 compra em conferência de outro lote não serve', () async {
      expect(await suggestedFor(purchaseLot: 'outro'), isEmpty);
    });

    test('R19.7 compra desmarcada do lote não serve de base', () async {
      expect(await suggestedFor(purchaseLot: 'lote', included: false), isEmpty);
    });

    test('R19.7 sem compra dividida do mesmo lugar propõe nada', () async {
      await insertManualEntry(
        db,
        id: 'estorno',
        accountId: wallet,
        cents: 3000,
        date: DateTime.utc(2026, 10, 10),
        income: true,
        description: 'Pizzaria',
        type: TransactionType.refund,
      );

      expect(await service.suggestRefundShares('estorno'), isEmpty);
    });
  });

  group('R19.8 Não vou receber', () {
    test('R19.8 perdoa das compras mais novas e o desfazer devolve', () async {
      await purchase('velha', 9000);
      await purchase('nova', 3000, day: 10);
      await service.assign('velha', [PersonShare(ana, -9000)]);
      await service.assign('nova', [PersonShare(ana, -3000)]);
      await insertManualEntry(
        db,
        id: 'pix-ana',
        accountId: wallet,
        cents: 4000,
        date: DateTime.utc(2026, 10, 12),
        income: true,
      );
      await service.linkPayment('pix-ana', ana);
      expect(await owedNow(db), {ana: 8000});

      final result = await service.waive(ana);

      expect(result.waivedCents, 8000);
      expect(await sharesByPerson(db, 'nova'), isEmpty);
      expect(await sharesByPerson(db, 'velha'), {ana: -4000});
      expect(await owedNow(db), {ana: 0});
      expect(await ownerSpent(db, october), 8000);

      await service.undoWaive(result);

      expect(await sharesByPerson(db, 'nova'), {ana: -3000});
      expect(await sharesByPerson(db, 'velha'), {ana: -9000});
      expect(await owedNow(db), {ana: 8000});
      expect(await ownerSpent(db, october), 0);
    });
  });

  group('R19.8 desfazer o perdão com cuidado', () {
    Future<WaiveResult> waiveAll() async {
      for (final (i, id) in ['a', 'b', 'c', 'd', 'e'].indexed) {
        await purchase(id, 1000, day: 1 + i);
        await service.assign(id, [PersonShare(ana, -1000)]);
      }
      return service.waive(ana);
    }

    test('R19.8 perdoar marca só esta nas compras que mudou', () async {
      final result = await waiveAll();

      expect(result.waivedCents, 5000);
      expect(await oneOff(['a', 'b', 'c', 'd', 'e']), everyElement(isTrue));

      await service.undoWaive(result);

      expect(await oneOff(['a', 'b', 'c', 'd', 'e']), everyElement(isFalse));
    });

    test(
      'R19.8 desfazer só devolve o que ficou como o perdão deixou',
      () async {
        final result = await waiveAll();
        await service.assign('a', [PersonShare(bia, -1000)]);
        await repo.update(
          'b',
          const TransactionsCompanion(amountCents: Value(-2000)),
        );
        await repo.updateReconciliation(
          'd',
          status: ReconciliationStatus.reconciled,
        );
        await transactions.delete({'e'});

        await service.undoWaive(result);

        expect(await sharesByPerson(db, 'a'), {bia: -1000});
        expect(await sharesByPerson(db, 'b'), isEmpty);
        expect(await sharesByPerson(db, 'c'), {ana: -1000});
        expect(await sharesByPerson(db, 'd'), isEmpty);
        expect(await sharesByPerson(db, 'e'), isEmpty);
      },
    );

    test('R19.8 desfazer o perdão respeita a marca mudada depois', () async {
      final ids = await installments();
      await service.assign(ids[0], [PersonShare(ana, -3000)]);
      final result = await service.waive(ana);
      await service.assign(ids[0], const [], andNext: true);

      await service.undoWaive(result);

      expect(await sharesByPerson(db, ids[0]), isEmpty);
      expect((await repo.byId(ids[0]))!.sharesOneOff, isFalse);
    });
  });

  group('R19.11 pessoas', () {
    test('R19.11 o mesmo nome devolve a pessoa que já existe', () async {
      final again = await service.createPerson('  ANA ');
      expect(again.id, ana);
      expect((await db.select(db.people).get()), hasLength(2));
    });

    test('R19.11 nome vazio é recusado', () async {
      expect(
        await refusal(() => service.createPerson('   ')),
        ShareRefusal.emptyName,
      );
    });

    test('R19.11 arquivada some das ativas e volta ao ser criada', () async {
      await service.archive(ana);
      final active = await load(activePeopleProvider);
      expect([for (final p in active) p.id], [bia]);

      final back = await service.createPerson('Ana');
      expect(back.id, ana);
      expect(back.archived, isFalse);
    });

    test('R19.11 nome de outra pessoa, arquivada ou não, é recusado', () async {
      await service.archive(bia);

      expect(
        await refusal(() => service.rename(ana, ' BIA ')),
        ShareRefusal.duplicateName,
      );
      expect(
        (await db.select(db.people).get()).map((p) => p.name),
        containsAll(['Ana', 'Bia']),
      );
    });

    test(
      'R19.11 trocar só as maiúsculas do próprio nome é permitido',
      () async {
        await service.rename(ana, 'ANA');

        expect(
          (await db.select(db.people).get()).map((p) => p.name),
          contains('ANA'),
        );
      },
    );

    test('R19.11 renomear quem não existe é recusado', () async {
      expect(
        await refusal(() => service.rename('fantasma', 'Cai')),
        ShareRefusal.notFound,
      );
    });

    test('R19.11 renomear grava o nome limpo', () async {
      await service.rename(ana, '  Ana   Paula ');
      expect(
        (await db.select(db.people).get()).map((p) => p.name),
        contains('Ana Paula'),
      );
    });
  });

  group('R19 providers', () {
    test('R19.3 saldo zerado para quem não tem partes', () async {
      final owed = await load(owedByPersonProvider);
      expect(owed, {ana: 0, bia: 0});
    });

    test('R19.2 lançamentos da pessoa, o mais novo primeiro', () async {
      await purchase('velha', 9000);
      await purchase('nova', 3000, day: 10);
      await service.assign('velha', [PersonShare(ana, -9000)]);
      await service.assign('nova', [PersonShare(ana, -1000)]);

      final entries = await load(personEntriesProvider(ana));

      expect([for (final e in entries) e.entry.id], ['nova', 'velha']);
      expect([for (final e in entries) e.shareCents], [-1000, -9000]);
      expect(await load(transactionSharesProvider('nova')), [
        PersonShare(ana, -1000),
      ]);
    });

    test('R19.2 o que é por pessoa ou por lançamento sai da memória', () async {
      final byPerson = container.listen(personEntriesProvider(ana), (_, _) {});
      final byRow = container.listen(
        transactionSharesProvider('nova'),
        (_, _) {},
      );
      expect(container.exists(personEntriesProvider(ana)), isTrue);

      byPerson.close();
      byRow.close();
      await container.pump();

      expect(container.exists(personEntriesProvider(ana)), isFalse);
      expect(container.exists(transactionSharesProvider('nova')), isFalse);
    });
  });

  group('R19.1 lançar já dividido', () {
    test('R19.1 a divisão do valor total é gravada com o lançamento', () async {
      final ids = await installments(
        total: 1,
        shares: [PersonShare(ana, 3000)],
      );

      expect(await sharesByPerson(db, ids.single), {ana: -3000});
      expect(await ownerSpent(db, october), 6000);
    });

    test('R9.7 R19.1 as parcelas somam a parte da pessoa no total', () async {
      final ids = await installments(
        total: 10,
        cents: 10000,
        shares: [PersonShare(ana, 3333)],
      );

      var sum = 0;
      for (final id in ids) {
        sum += (await sharesByPerson(db, id))[ana] ?? 0;
      }
      expect(sum, -3333);
    });

    test('R9.7 R19.1 dividida ao meio, cada parcela é toda das duas', () async {
      final ids = await installments(
        cents: 10000,
        shares: [PersonShare(ana, 5000), PersonShare(bia, 5000)],
      );

      final totals = <String, int>{};
      for (final id in ids) {
        final row = (await repo.byId(id))!;
        final shares = await sharesByPerson(db, id);
        expect(shares.values.fold<int>(0, (t, v) => t + v), row.amountCents);
        expect(row.othersCents, row.amountCents);
        shares.forEach(
          (p, v) => totals.update(p, (t) => t + v, ifAbsent: () => v),
        );
      }
      expect(totals, {ana: -5000, bia: -5000});
    });

    test('R10.9 o valor que é seu é o total menos as partes', () {
      final draft = ManualEntryDraft(
        amountCents: 9000,
        categoryId: restaurants,
        accountId: wallet,
        date: today,
        shares: [PersonShare(ana, 3000), PersonShare(bia, 1000)],
      );

      expect(draft.ownAmountCents, 5000);
    });

    test('R19.3 entrada com partes é recusada e nada é gravado', () async {
      await expectLater(
        container
            .read(manualEntryServiceProvider)
            .save(
              ManualEntryDraft(
                amountCents: 9000,
                categoryId: restaurants,
                accountId: wallet,
                date: DateTime.utc(2026, 10, 5),
                income: true,
                shares: [PersonShare(ana, 3000)],
              ),
            ),
        throwsArgumentError,
      );
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('R19.1 partes que passam do valor não gravam nada', () async {
      await expectLater(
        container
            .read(manualEntryServiceProvider)
            .save(
              ManualEntryDraft(
                amountCents: 9000,
                categoryId: restaurants,
                accountId: wallet,
                date: DateTime.utc(2026, 10, 5),
                shares: [PersonShare(ana, 9500)],
              ),
            ),
        throwsArgumentError,
      );
      expect(await db.select(db.transactions).get(), isEmpty);
    });
  });
}
