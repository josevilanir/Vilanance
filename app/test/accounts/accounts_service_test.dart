import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/application/accounts_service.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late AccountsService service;
  late AccountsRepository accounts;

  setUp(() {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 19)),
      ],
    );
    service = container.read(accountsServiceProvider);
    accounts = AccountsRepository(db);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<String> card() => service.create(
    name: ' BB Cartão ',
    institution: Institution.bancoDoBrasil,
    kind: AccountKind.creditCard,
    closingDay: 3,
    dueDay: 10,
  );

  test('§4 cria cartão com os dias e nome sem espaços nas pontas', () async {
    final row = (await accounts.byId(await card()))!;
    expect(row.name, 'BB Cartão');
    expect((row.closingDay, row.dueDay), (3, 10));
  });

  test(
    '§4 cartão sem dias, conta com dias, nome vazio e Carteira: recusa',
    () async {
      for (final attempt in <Future<String> Function()>[
        () => service.create(
          name: 'X',
          institution: Institution.nubank,
          kind: AccountKind.creditCard,
        ),
        () => service.create(
          name: 'X',
          institution: Institution.nubank,
          kind: AccountKind.checking,
          closingDay: 1,
          dueDay: 2,
        ),
        () => service.create(
          name: '  ',
          institution: Institution.nubank,
          kind: AccountKind.checking,
        ),
        () => service.create(
          name: 'Outra carteira',
          institution: Institution.none,
          kind: AccountKind.wallet,
        ),
      ]) {
        await expectLater(attempt(), throwsA(isA<AccountRejected>()));
      }
      expect(await accounts.active(), hasLength(1));
    },
  );

  test('editar muda nome e dias, não o tipo', () async {
    final id = await card();
    await service.update(id, name: 'Ourocard', closingDay: 5, dueDay: 12);
    final row = (await accounts.byId(id))!;
    expect(row.name, 'Ourocard');
    expect((row.closingDay, row.dueDay), (5, 12));
    expect(row.kind, AccountKind.creditCard);
  });

  test('a Carteira é do sistema: não edita nem arquiva', () async {
    final wallet = (await accounts.wallet()).id;
    await expectLater(
      service.update(wallet, name: 'Bolso'),
      throwsA(isA<AccountRejected>()),
    );
    await expectLater(service.archive(wallet), throwsA(isA<AccountRejected>()));
  });

  test('arquivar tira da lista; com recebimento pendente, recusa', () async {
    final id = await card();
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'pendente',
            accountId: Value(id),
            fileName: 'f.csv',
            fileHash: 'h',
            format: 'bbCardCsv',
            status: BatchStatus.staging,
            createdAt: DateTime.utc(2026, 10, 19),
          ),
        );
    await expectLater(service.archive(id), throwsA(isA<AccountRejected>()));

    await (db.update(
      db.importBatches,
    )..where((b) => b.id.equals('pendente'))).write(
      const ImportBatchesCompanion(status: Value(BatchStatus.discarded)),
    );
    await service.archive(id);
    expect((await accounts.active()).map((a) => a.id), isNot(contains(id)));
  });
}
