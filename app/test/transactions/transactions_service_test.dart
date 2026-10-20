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
          cleanDescription: 'Cinema',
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
}
