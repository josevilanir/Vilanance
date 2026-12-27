import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/import_batches/application/batch_history_service.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/transactions/application/transactions_service.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/share_fixtures.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 19, 12);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late TransactionsService service;
  late String card;

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    service = container.read(transactionsServiceProvider);
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'lote',
            accountId: Value(card),
            fileName: 'fatura.csv',
            fileHash: 'h',
            format: 'nubankCardCsv',
            status: BatchStatus.confirmed,
            periodStart: Value(DateTime.utc(2026, 9, 26)),
            periodEnd: Value(DateTime.utc(2026, 10, 25)),
            createdAt: today,
          ),
        );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> insert(
    String id, {
    TransactionOrigin origin = TransactionOrigin.manual,
    ReconciliationStatus? status,
    String? reconciledWith,
    DateTime? date,
    String description = 'Cinema',
    int amountCents = -8000,
    TransactionType type = TransactionType.purchase,
    String? originalDescription,
    String? group,
    int? number,
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: card,
          batchId: Value(origin == TransactionOrigin.imported ? 'lote' : null),
          origin: origin,
          purchaseDate: date ?? DateTime.utc(2026, 10, 12),
          competence: YearMonth(2026, 10),
          cleanDescription: description,
          originalDescription: Value(originalDescription),
          installmentGroupId: Value(group),
          installmentNumber: Value(number),
          installmentTotal: Value(number == null ? null : 3),
          amountCents: amountCents,
          type: type,
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: Value(status),
          reconciledWithId: Value(reconciledWith),
          pairKind: Value(reconciledWith == null ? null : PairKind.automatic),
          createdAt: today,
        ),
      );

  Future<TransactionRow?> find(String id) => (db.select(
    db.transactions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  group('R2.2 desfazer a transferência devolve as partes', () {
    late PeopleRepository people;
    late String ana;
    late String bia;

    setUp(() async {
      people = PeopleRepository(db);
      ana = await people.create(name: 'Ana', now: today);
      bia = await people.create(name: 'Bia', now: today);
      await insert('m');
      await people.replaceShares('m', [PersonShare(ana, -3000)]);
    });

    Future<OwnTransferChange> mark() async =>
        (await service.setOwnTransfer('m', value: true))!;

    test('R2.2 devolve partes, soma e desliga a transferência', () async {
      final change = await mark();
      expect(await sharesByPerson(db, 'm'), isEmpty);

      await service.undoOwnTransfer(change);

      expect((await find('m'))!.ownTransfer, isFalse);
      expect((await find('m'))!.othersCents, -3000);
      expect(await sharesByPerson(db, 'm'), {ana: -3000});
    });

    test('R2.2 sem partes não há o que desfazer', () async {
      await insert('n');

      expect(await service.setOwnTransfer('n', value: true), isNull);
      expect(await service.setOwnTransfer('m', value: false), isNull);
    });

    test('R2.2 não pisa em marcação feita depois', () async {
      final change = await mark();
      await service.setOwnTransfer('m', value: false);
      await people.replaceShares('m', [PersonShare(bia, -1000)]);

      await service.undoOwnTransfer(change);

      expect(await sharesByPerson(db, 'm'), {bia: -1000});
    });

    test('R2.2 não pisa em valor mudado depois', () async {
      final change = await mark();
      await service.editManual('m', amountCents: 2000);

      await service.undoOwnTransfer(change);

      expect((await find('m'))!.ownTransfer, isTrue);
      expect(await sharesByPerson(db, 'm'), isEmpty);
    });

    test('R19.5 não pisa em "só esta" mudada depois', () async {
      final change = await mark();
      await (db.update(db.transactions)..where((t) => t.id.equals('m'))).write(
        const TransactionsCompanion(sharesOneOff: Value(true)),
      );

      await service.undoOwnTransfer(change);

      expect((await find('m'))!.ownTransfer, isTrue);
      expect(await sharesByPerson(db, 'm'), isEmpty);
    });

    test('R2.2 linha que sumiu não recebe as partes de volta', () async {
      final change = await mark();
      await service.delete({'m'});

      await service.undoOwnTransfer(change);

      expect(await find('m'), isNull);
      expect(await db.select(db.transactionShares).get(), isEmpty);
    });

    test('R11.6 não devolve partes a manual já conciliado', () async {
      final change = await mark();
      await (db.update(db.transactions)..where((t) => t.id.equals('m'))).write(
        const TransactionsCompanion(
          reconciliationStatus: Value(ReconciliationStatus.reconciled),
        ),
      );

      await service.undoOwnTransfer(change);

      expect((await find('m'))!.ownTransfer, isTrue);
      expect(await sharesByPerson(db, 'm'), isEmpty);
    });

    test('R2.2 falha ao marcar não apaga as partes', () async {
      await db.customStatement(
        'CREATE TRIGGER fail_delete BEFORE DELETE ON transaction_shares '
        "BEGIN SELECT RAISE(ABORT, 'falha'); END",
      );

      await expectLater(
        service.setOwnTransfer('m', value: true),
        throwsA(anything),
      );

      expect((await find('m'))!.ownTransfer, isFalse);
      expect(await sharesByPerson(db, 'm'), {ana: -3000});
    });
  });

  group('invariante 2: excluir o importado devolve o manual', () {
    test(
      'R11.10 data dentro do período do lote: volta como não encontrado',
      () async {
        await insert('i', origin: TransactionOrigin.imported);
        await insert(
          'm',
          status: ReconciliationStatus.reconciled,
          reconciledWith: 'i',
        );

        await service.delete({'i'});

        final manual = await find('m');
        expect(await find('i'), isNull);
        expect(manual!.reconciliationStatus, ReconciliationStatus.notFound);
        expect(manual.reconciledWithId, isNull);
        expect(manual.pairKind, isNull);
      },
    );

    test('R11.10 data depois do período: volta a aguardar', () async {
      await insert('i', origin: TransactionOrigin.imported);
      await insert(
        'm',
        status: ReconciliationStatus.reconciled,
        reconciledWith: 'i',
        date: DateTime.utc(2026, 10, 28),
      );

      await service.delete({'i'});

      expect(
        (await find('m'))!.reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
    });

    test('excluir importado e manual juntos apaga os dois', () async {
      await insert('i', origin: TransactionOrigin.imported);
      await insert(
        'm',
        status: ReconciliationStatus.reconciled,
        reconciledWith: 'i',
      );
      await service.delete({'i', 'm'});
      expect(await db.select(db.transactions).get(), isEmpty);
    });
  });

  test('trocar categoria e marcar entre contas em lote', () async {
    await insert('a', status: ReconciliationStatus.awaiting);
    await insert('b', status: ReconciliationStatus.awaiting);
    final lazer = (await db.select(db.categories).get())
        .firstWhere((c) => c.name == 'Lazer')
        .id;

    await service.changeCategory({'a', 'b'}, lazer);
    await service.markOwnTransfer({'a'});

    expect((await find('a'))!.categoryId, lazer);
    expect((await find('b'))!.categoryId, lazer);
    expect((await find('a'))!.ownTransfer, isTrue);
    expect((await find('b'))!.ownTransfer, isFalse);
  });

  group('R15.6 trocar para investimento um lançamento com pessoa', () {
    late PeopleRepository people;
    late String ana;
    late String? before;

    setUp(() async {
      people = PeopleRepository(db);
      ana = await people.create(name: 'Ana', now: today);
      await insert('a');
      await insert('b');
      await people.replaceShares('b', [PersonShare(ana, -3000)]);
      before = (await find('a'))!.categoryId;
    });

    final refused = throwsA(isA<SharedInvestmentException>());

    Future<void> expectUntouched() async {
      for (final id in ['a', 'b']) {
        expect((await find(id))!.categoryId, before, reason: id);
        expect((await find(id))!.cleanDescription, 'Cinema', reason: id);
      }
      expect(await sharesByPerson(db, 'b'), {ana: -3000});
      expect(await db.select(db.merchantRules).get(), isEmpty);
    }

    test('R15.6 em massa, um com pessoa recusa todos', () async {
      await expectLater(
        service.changeCategory({'a', 'b'}, investmentCategoryId),
        refused,
      );
      await expectUntouched();
    });

    for (final scope in [ApplyScope.onlyThis, ApplyScope.thisAndFuture]) {
      test('R15.6 ${scope.name} no lançamento com pessoa recusa', () async {
        await expectLater(
          service.recategorize(
            'b',
            scope: scope,
            newCategoryId: investmentCategoryId,
          ),
          refused,
        );
        await expectUntouched();
      });
    }

    test('R15.6 R7.2 "Todos" recusa por um alcançado com pessoa', () async {
      await expectLater(
        service.recategorize(
          'a',
          scope: ApplyScope.all,
          newCategoryId: investmentCategoryId,
          newDescription: 'Nu Reserva',
        ),
        refused,
      );
      await expectUntouched();
    });

    test('R15.6 entrada de uma pessoa não vira resgate', () async {
      await insert('pix', amountCents: 5000, type: TransactionType.transferIn);
      await people.replaceShares('pix', [PersonShare(ana, 5000)]);

      await expectLater(
        service.changeCategory({'pix'}, investmentWithdrawalCategoryId),
        refused,
      );
      expect((await find('pix'))!.categoryId, isNull);
    });

    test('R15.6 sem pessoa a troca acontece', () async {
      await service.changeCategory({'a'}, investmentCategoryId);

      expect((await find('a'))!.categoryId, investmentCategoryId);
    });

    test('R15.6 desfazer a transferência não devolve a pessoa a um '
        'investimento', () async {
      final change = (await service.setOwnTransfer('b', value: true))!;
      await service.changeCategory({'b'}, investmentCategoryId);

      await service.undoOwnTransfer(change);

      expect((await find('b'))!.ownTransfer, isFalse);
      expect((await find('b'))!.categoryId, investmentCategoryId);
      expect(await sharesByPerson(db, 'b'), isEmpty);
      expect((await find('b'))!.othersCents, 0);
    });
  });

  group('T04 só manual aberto muda valor, data e conta', () {
    test('conciliado e importado são recusados no serviço', () async {
      await insert('i', origin: TransactionOrigin.imported);
      await insert(
        'm',
        status: ReconciliationStatus.reconciled,
        reconciledWith: 'i',
      );
      expect(() => service.editManual('m', amountCents: 1), throwsStateError);
      expect(() => service.editManual('i', amountCents: 1), throwsStateError);
      expect((await find('m'))!.amountCents, -8000);
    });

    test(
      'R1 data nova recalcula a competência; valor mantém o sinal',
      () async {
        await insert('m', status: ReconciliationStatus.awaiting);
        await service.editManual(
          'm',
          amountCents: 9000,
          date: DateTime(2026, 9, 30),
        );
        final row = (await find('m'))!;
        expect(row.amountCents, -9000);
        expect(row.purchaseDate, DateTime.utc(2026, 9, 30));
        expect(row.competence, YearMonth(2026, 9));
      },
    );

    test('R11.8 "Mudar conta" para a Carteira deixa de conciliar', () async {
      await insert('m', status: ReconciliationStatus.notFound);
      final wallet = (await AccountsRepository(db).wallet()).id;
      await service.editManual('m', accountId: wallet);
      final row = (await find('m'))!;
      expect(row.accountId, wallet);
      expect(row.reconciliationStatus, ReconciliationStatus.none);
    });
  });

  test('R11.8 "Manter" volta a aguardar a próxima fatura', () async {
    await insert('m', status: ReconciliationStatus.notFound);
    await service.keepWaiting('m');
    expect(
      (await find('m'))!.reconciliationStatus,
      ReconciliationStatus.awaiting,
    );
  });

  test('R11.10 "Separar" pelo lado do manual mantém os dois', () async {
    await insert('i', origin: TransactionOrigin.imported);
    await insert(
      'm',
      status: ReconciliationStatus.reconciled,
      reconciledWith: 'i',
    );
    await service.separate('m');
    expect(await find('i'), isNotNull);
    final manual = (await find('m'))!;
    expect(manual.reconciliationStatus, ReconciliationStatus.notFound);
    expect(manual.reconciledWithId, isNull);
  });

  group('R7.2 D01 aplicar para outros', () {
    late String transport;
    late String travel;

    setUp(() async {
      final categories = await db.select(db.categories).get();
      transport = categories.firstWhere((c) => c.name == 'Transporte').id;
      travel = categories.firstWhere((c) => c.name == 'Viagem').id;
      await insert(
        'u1',
        description: 'Uber',
        status: ReconciliationStatus.awaiting,
      );
      await insert(
        'u2',
        description: 'UBER',
        status: ReconciliationStatus.awaiting,
      );
      await insert(
        'x',
        description: 'Padaria',
        status: ReconciliationStatus.awaiting,
      );
    });

    Future<List<MerchantRuleRow>> rules() => db.select(db.merchantRules).get();

    test('conta os da mesma descrição normalizada', () async {
      expect(await service.countSameMerchant('u1'), 2);
    });

    test('Só este: muda um, sem regra', () async {
      await service.recategorize(
        'u1',
        scope: ApplyScope.onlyThis,
        newCategoryId: travel,
      );
      expect((await find('u1'))!.categoryId, travel);
      expect((await find('u2'))!.categoryId, isNot(travel));
      expect(await rules(), isEmpty);
    });

    test('Este e os próximos: muda um e cria a regra', () async {
      await service.recategorize(
        'u1',
        scope: ApplyScope.thisAndFuture,
        newCategoryId: transport,
      );
      expect((await find('u2'))!.categoryId, isNot(transport));
      final rule = (await rules()).single;
      expect(rule.categoryId, transport);
      expect(rule.origin, RuleOrigin.user);
    });

    test(
      'Todos: muda os confirmados da mesma descrição e cria a regra',
      () async {
        await service.recategorize(
          'u1',
          scope: ApplyScope.all,
          newCategoryId: travel,
          newDescription: 'Uber Viagens',
        );
        for (final id in ['u1', 'u2']) {
          final row = (await find(id))!;
          expect(row.categoryId, travel, reason: id);
          expect(row.cleanDescription, 'Uber Viagens', reason: id);
        }
        expect((await find('x'))!.categoryId, isNot(travel));
        expect(await rules(), hasLength(1));
      },
    );
  });

  Future<List<TransactionRow>> allRows() => (db.select(
    db.transactions,
  )..orderBy([(t) => OrderingTerm(expression: t.id)])).get();

  Future<List<InstallmentGroupRow>> allGroups() =>
      db.select(db.installmentGroups).get();

  Future<Object> monthSums() async {
    final month = YearMonth(2026, 10);
    final sums = summarizeMonth(
      month,
      await TransactionsRepository(db).ledgerFor(month),
    );
    return [
      sums.spentCents,
      sums.incomeCents,
      sums.spentByCategory,
      sums.spentByAccount,
      sums.spentByMerchant,
    ];
  }

  Future<void> insertGroup() => db
      .into(db.installmentGroups)
      .insert(
        InstallmentGroupsCompanion.insert(
          id: 'g',
          accountId: card,
          cleanDescription: 'Sofá',
          totalInstallments: 3,
          installmentAmountCents: -8000,
          purchaseDate: DateTime.utc(2026, 10, 12),
        ),
      );

  Future<void> insertPair() async {
    await insert('i', origin: TransactionOrigin.imported, reconciledWith: 'm');
    await insert(
      'm',
      status: ReconciliationStatus.reconciled,
      reconciledWith: 'i',
    );
  }

  Future<void> expectUnpaired(String importedId) async {
    final imported = (await find(importedId))!;
    expect(imported.reconciledWithId, isNull);
    expect(imported.pairKind, isNull);
  }

  Future<void> expectRoundTrip(Set<String> ids) async {
    final rows = await allRows();
    final groups = await allGroups();
    final sums = await monthSums();

    final deleted = await service.delete(ids);
    for (final id in ids) {
      expect(await find(id), isNull, reason: id);
    }
    await service.restore(deleted);

    expect(await allRows(), rows);
    expect(await allGroups(), groups);
    expect(await monthSums(), sums);
  }

  group('R9.13 excluir e desfazer devolve o que havia', () {
    test('R9.13 manual', () async {
      await insert('m', status: ReconciliationStatus.awaiting);
      await expectRoundTrip({'m'});
    });

    test('R9.13 parcela devolve a linha e mantém o grupo', () async {
      await insertGroup();
      await insert('p1', group: 'g', number: 1);
      await insert('p2', group: 'g', number: 2);
      await expectRoundTrip({'p1'});
    });

    test('R9.13 última parcela devolve também o grupo', () async {
      await insertGroup();
      await insert('p1', group: 'g', number: 1);
      await expectRoundTrip({'p1'});
    });

    test('R9.13 R11.10 importado devolve o par do manual', () async {
      await insertPair();
      await expectRoundTrip({'i'});
    });

    test('R9.13 R11 par excluído junto volta sem contar em dobro', () async {
      await insertPair();
      await expectRoundTrip({'i', 'm'});
    });

    test('R9.13 manual que ganhou outro par fica como está', () async {
      await insertPair();
      await insert('j', origin: TransactionOrigin.imported);
      final deleted = await service.delete({'i'});
      await TransactionsRepository(db).updateReconciliation(
        'm',
        status: ReconciliationStatus.reconciled,
        reconciledWithId: 'j',
        pairKind: PairKind.suggested,
      );
      final repaired = await find('m');

      await service.restore(deleted);

      await expectUnpaired('i');
      expect(await find('m'), repaired);
    });

    test('R9.13 manual excluído depois não ressuscita', () async {
      await insertPair();
      final deleted = await service.delete({'i'});
      await service.delete({'m'});

      await service.restore(deleted);

      await expectUnpaired('i');
      expect(await find('m'), isNull);
    });

    test('R11 manual movido para a Carteira não volta a formar par', () async {
      await insertPair();
      final deleted = await service.delete({'i'});
      final wallet = (await AccountsRepository(db).wallet()).id;
      await service.editManual('m', accountId: wallet);
      final moved = await find('m');

      await service.restore(deleted);

      await expectUnpaired('i');
      expect(await find('m'), moved);
    });

    test('R11.11 recebimento desfeito não traz o importado de volta', () async {
      await insertPair();
      final deleted = await service.delete({'i'});
      await container.read(batchHistoryServiceProvider).undo('lote');
      final rows = await allRows();
      final sums = await monthSums();

      await expectLater(service.restore(deleted), throwsStateError);

      expect(await allRows(), rows);
      expect(await monthSums(), sums);
    });

    test('R11.11 manual volta a aguardar sem o par desfeito', () async {
      await insertPair();
      final deleted = await service.delete({'m'});
      await container.read(batchHistoryServiceProvider).undo('lote');

      await service.restore(deleted);

      final manual = (await allRows()).single;
      expect(manual.id, 'm');
      expect(manual.reconciliationStatus, ReconciliationStatus.awaiting);
      expect(manual.reconciledWithId, isNull);
      expect(manual.pairKind, isNull);
      final sums = summarizeMonth(
        YearMonth(2026, 10),
        await TransactionsRepository(db).ledgerFor(YearMonth(2026, 10)),
      );
      expect(sums.spentCents, 8000);
    });

    test('R9.13 falha no meio não grava nada', () async {
      await insertGroup();
      await insert('p1', group: 'g', number: 1);
      await insert('z', status: ReconciliationStatus.awaiting);
      final deleted = await service.delete({'p1', 'z'});
      await insert('z', description: 'Outro');
      final rows = await allRows();

      await expectLater(service.restore(deleted), throwsA(anything));

      expect(await allRows(), rows);
      expect(await allGroups(), isEmpty);
    });

    test('R9.13 lote apagado não devolve linha nem par', () async {
      await insertPair();
      final deleted = await service.delete({'i'});
      await db.delete(db.importBatches).go();
      final rows = await allRows();

      await expectLater(service.restore(deleted), throwsStateError);

      expect(await allRows(), rows);
    });
  });

  group('R7.2 regra oferecida depois de aplicar só neste', () {
    test('R7.2 manual: o padrão sai do nome de antes', () async {
      await insert('m', description: 'Padaria Sol');
      final travel = (await db.select(db.categories).get())
          .firstWhere((c) => c.name == 'Viagem')
          .id;

      final proposal = await service.proposeRule(
        'm',
        newDescription: ' Lanche ',
        newCategoryId: travel,
      );
      await service.recategorize(
        'm',
        scope: ApplyScope.onlyThis,
        newDescription: 'Lanche',
      );
      await service.addRule(proposal);

      final rule = (await db.select(db.merchantRules).get()).single;
      expect(rule.pattern, merchantCore('Padaria Sol'));
      expect(rule.cleanName, 'Lanche');
      expect(rule.categoryId, travel);
      expect(rule.origin, RuleOrigin.user);
    });

    test('R7.2 importado: o padrão sai do texto do banco', () async {
      await insert(
        'i',
        origin: TransactionOrigin.imported,
        originalDescription: 'PAG*PADOCA 123',
      );
      final proposal = await service.proposeRule('i', newDescription: ' ');
      expect(proposal.pattern, merchantCore('PAG*PADOCA 123'));
      expect(proposal.cleanName, isNull);
    });
  });

  group('R7.6 natureza comum da seleção', () {
    test('R7.6 gastos e estorno são gasto', () async {
      await insert('a');
      await insert('b', amountCents: 500, type: TransactionType.refund);
      expect(await service.sharedNature({'a', 'b'}), CategoryNature.expense);
    });

    test('R7.6 só entradas são entrada', () async {
      await insert('a', amountCents: 500);
      expect(await service.sharedNature({'a'}), CategoryNature.income);
    });

    test('R7.6 mistura e seleção vazia não têm natureza', () async {
      await insert('a');
      await insert('b', amountCents: 500);
      expect(await service.sharedNature({'a', 'b'}), isNull);
      expect(await service.sharedNature({}), isNull);
    });
  });
}
