import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/share_fixtures.dart';
import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late PeopleRepository people;
  late String wallet;
  late String ana;
  late String bia;
  final day = DateTime.utc(2026, 10, 5);
  final october = YearMonth(2026, 10);

  setUp(() async {
    db = openTestDatabase();
    people = PeopleRepository(db);
    wallet = (await AccountsRepository(db).wallet()).id;
    ana = await people.create(name: 'Ana', now: DateTime.utc(2026, 10, 1));
    bia = await people.create(name: 'Bia', now: DateTime.utc(2026, 10, 2));
    await insertManualEntry(
      db,
      id: 'jantar',
      accountId: wallet,
      cents: 9000,
      date: day,
    );
  });
  tearDown(() => db.close());

  Future<int> othersOf(String id) async =>
      (await TransactionsRepository(db).byId(id))!.othersCents;

  test(
    'R19.11 pessoa nova entra ativa, renomeia e arquiva sem sumir',
    () async {
      await people.rename(ana, 'Ana Souza');
      await people.archive(bia);

      expect((await people.watchActive().first).map((p) => p.name), [
        'Ana Souza',
      ]);
      final all = await people.watchAll().first;
      expect(all.map((p) => (p.name, p.archived)), [
        ('Ana Souza', false),
        ('Bia', true),
      ]);
    },
  );

  test('R19.1 gravar partes soma em othersCents no mesmo lançamento', () async {
    await people.replaceShares('jantar', [
      PersonShare(ana, -3000),
      PersonShare(bia, -2000),
    ]);

    expect(await othersOf('jantar'), -5000);
    final rows = await people.sharesOf({'jantar'});
    expect(
      {for (final r in rows) r.personId: r.amountCents},
      {ana: -3000, bia: -2000},
    );
  });

  test('R19.1 trocar as partes troca tudo e mantém a soma', () async {
    await people.replaceShares('jantar', [
      PersonShare(ana, -3000),
      PersonShare(bia, -2000),
    ]);
    await people.replaceShares('jantar', [PersonShare(bia, -4500)]);

    expect(await othersOf('jantar'), -4500);
    final rows = await people.sharesOf({'jantar'});
    expect(rows.map((r) => (r.personId, r.amountCents)), [(bia, -4500)]);
  });

  test('R19.1 remover as partes zera othersCents', () async {
    await people.replaceShares('jantar', [PersonShare(ana, -3000)]);
    await people.replaceShares('jantar', const []);

    expect(await othersOf('jantar'), 0);
    expect(await people.sharesOf({'jantar'}), isEmpty);
  });

  test('R19.1 parte inválida não grava nada', () async {
    await people.replaceShares('jantar', [PersonShare(ana, -3000)]);

    await expectLater(
      people.replaceShares('jantar', [PersonShare(ana, -9500)]),
      throwsArgumentError,
    );
    await expectLater(
      people.replaceShares('jantar', [PersonShare(ana, 1000)]),
      throwsArgumentError,
    );
    expect(await othersOf('jantar'), -3000);
    expect((await people.sharesOf({'jantar'})).single.amountCents, -3000);
  });

  test('R19.1 lançamento que não existe não ganha partes', () async {
    await expectLater(
      people.replaceShares('fantasma', [PersonShare(ana, -100)]),
      throwsStateError,
    );
    expect(await db.select(db.transactionShares).get(), isEmpty);
  });

  test('R19.11 apagar o lançamento leva as partes junto', () async {
    await people.replaceShares('jantar', [PersonShare(ana, -3000)]);

    await TransactionsRepository(db).deleteByIds({'jantar'});

    expect(await db.select(db.transactionShares).get(), isEmpty);
    expect(await db.select(db.people).get(), hasLength(2));
  });

  test('R19.1 devolver as partes (desfazer) refaz othersCents', () async {
    await people.replaceShares('jantar', [
      PersonShare(ana, -3000),
      PersonShare(bia, -2000),
    ]);
    final repo = TransactionsRepository(db);
    final kept = (await repo.byId('jantar'))!;
    final shares = await people.sharesOf({'jantar'});
    await repo.deleteByIds({'jantar'});

    await repo.insertRows([kept.copyWith(othersCents: 0)]);
    await people.restoreShares(shares);

    expect(await othersOf('jantar'), -5000);
    expect(await people.sharesOf({'jantar'}), hasLength(2));
  });

  test('R19.1 sharesOf só devolve os lançamentos pedidos', () async {
    await insertManualEntry(
      db,
      id: 'cafe',
      accountId: wallet,
      cents: 800,
      date: day,
    );
    await people.replaceShares('jantar', [PersonShare(ana, -3000)]);
    await people.replaceShares('cafe', [PersonShare(bia, -400)]);

    final rows = await people.sharesOf({'cafe'});

    expect(rows.map((r) => r.transactionId), ['cafe']);
  });

  group('refaz o stream quando as partes mudam', () {
    test('R19.1 watchLedgerFor traz othersCents novo', () async {
      final stream = TransactionsRepository(db).watchLedgerFor(october);
      final seen = expectLater(
        stream.map((l) => l.single.othersCents),
        emitsInOrder([0, -3000, 0]),
      );
      await Future<void>.delayed(Duration.zero);
      await people.replaceShares('jantar', [PersonShare(ana, -3000)]);
      await Future<void>.delayed(Duration.zero);
      await people.replaceShares('jantar', const []);
      await seen;
    });

    test('R19.1 watchConfirmedIn traz othersCents novo', () async {
      final stream = TransactionsRepository(db).watchConfirmedIn(october);
      final seen = expectLater(
        stream.map((l) => l.single.othersCents),
        emitsInOrder([0, -3000]),
      );
      await Future<void>.delayed(Duration.zero);
      await people.replaceShares('jantar', [PersonShare(ana, -3000)]);
      await seen;
    });

    test('R19.1 watchById traz othersCents novo', () async {
      final stream = TransactionsRepository(db).watchById('jantar');
      final seen = expectLater(
        stream.map((r) => r!.othersCents),
        emitsInOrder([0, -3000]),
      );
      await Future<void>.delayed(Duration.zero);
      await people.replaceShares('jantar', [PersonShare(ana, -3000)]);
      await seen;
    });

    test('R19.3 watchShareEntries só traz lançamento com partes', () async {
      await insertManualEntry(
        db,
        id: 'cafe',
        accountId: wallet,
        cents: 800,
        date: day,
      );
      String describe(ShareEntry e) =>
          '${e.entry.id} ${e.entry.othersCents} '
          '${e.shares.map((s) => '${s.personId}=${s.amountCents}').join(',')}';
      final seen = expectLater(
        people.watchShareEntries().map((list) => list.map(describe).toList()),
        emitsInOrder([
          isEmpty,
          ['jantar -3000 $ana=-3000'],
          ['jantar -5000 $ana=-3000,$bia=-2000'],
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await people.replaceShares('jantar', [PersonShare(ana, -3000)]);
      await Future<void>.delayed(Duration.zero);
      await people.replaceShares('jantar', [
        PersonShare(ana, -3000),
        PersonShare(bia, -2000),
      ]);
      await seen;
    });
  });
}
