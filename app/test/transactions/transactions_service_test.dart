import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/transactions/application/transactions_service.dart';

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
          amountCents: -8000,
          type: TransactionType.purchase,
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
}
