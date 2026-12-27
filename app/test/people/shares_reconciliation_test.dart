import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/import_batches/application/batch_confirmation_service.dart';
import 'package:vilanance/import_batches/application/batch_history_service.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/people/application/people_service.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';
import 'package:vilanance/transactions/application/transactions_service.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/fake_statement_files.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 30, 12);
final october = YearMonth(2026, 10);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late ReceiveService receive;
  late BatchReconciliationService reconciliation;
  late BatchConfirmationService confirmation;
  late BatchHistoryService history;
  late TransactionsService transactions;
  late PeopleService people;
  late TransactionsRepository repo;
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
    receive = container.read(receiveServiceProvider);
    reconciliation = container.read(batchReconciliationServiceProvider);
    confirmation = container.read(batchConfirmationServiceProvider);
    history = container.read(batchHistoryServiceProvider);
    transactions = container.read(transactionsServiceProvider);
    people = container.read(peopleServiceProvider);
    repo = TransactionsRepository(db);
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
    ana = (await people.createPerson('Ana')).id;
    bia = (await people.createPerson('Bia')).id;
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<String>> launch(
    int cents,
    DateTime date, {
    List<PersonShare> shares = const [],
    int installments = 1,
    String? description,
    String? categoryId,
  }) async {
    final saved =
        await container
                .read(manualEntryServiceProvider)
                .save(
                  ManualEntryDraft(
                    amountCents: cents,
                    categoryId: categoryId ?? restaurants,
                    accountId: card,
                    date: date,
                    description: description,
                    installments: installments,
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

  Future<String> reconciled(StatementFile file) async {
    final batchId = (await receive.start(file) as ReceiveStarted).batchId;
    await reconciliation.ensureReconciled(batchId);
    return batchId;
  }

  Future<String> imported(String batchId, String description) async =>
      (await repo.byBatch(
        batchId,
      )).singleWhere((r) => r.originalDescription == description).id;

  Future<String> confirmed(String line) async {
    final batchId = await reconciled(cardCsv([line]));
    await confirmation.confirm(batchId);
    return (await repo.byBatch(batchId)).single.id;
  }

  Future<TransactionRow> row(String id) async => (await repo.byId(id))!;

  Future<int> batchOwnerSpent(String batchId) async => summarizeMonth(october, [
    for (final r in await repo.byBatch(batchId)) toLedgerEntry(r),
  ]).spentCents;

  final barDay = DateTime.utc(2026, 10, 12);
  final barFile = cardCsv(['2026-10-12,PAG*BARDOZE,80.00']);
  final tipFile = cardCsv(['2026-10-12,PAG*BARDOZE,88.00']);

  group('R19.6 confirmar copia a marcação', () {
    test('R19.6 valor igual: a cópia vai para o importado e a dívida não '
        'dobra', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      final summary = await confirmation.summary(batchId);

      await confirmation.confirm(batchId);

      expect((await row(manual)).reconciledWithId, bar);
      expect(await sharesByPerson(db, bar), {ana: -4000});
      expect(await sharesByPerson(db, manual), {ana: -4000});
      expect(await owedNow(db), {ana: 4000});
      expect(await ownerSpent(db, october), 4000);
      expect(summary.fileSpentCents, 4000);
    });

    test('R19.6 valor diferente (gorjeta): a parte acompanha a '
        'proporção', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(tipFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await db
          .into(db.budgets)
          .insert(
            BudgetsCompanion.insert(
              id: 'teto',
              categoryId: restaurants,
              kind: BudgetKind.fixedAmount,
              amountCents: const Value(20000),
              validFrom: YearMonth(2026, 1),
            ),
          );
      final summary = await confirmation.summary(batchId);

      await confirmation.confirm(batchId);

      expect((await row(manual)).reconciledWithId, bar);
      expect(await sharesByPerson(db, bar), {ana: -4400});
      expect(await sharesByPerson(db, manual), {ana: -4000});
      expect((await row(bar)).othersCents, -4400);
      expect(await owedNow(db), {ana: 4400});
      expect(await ownerSpent(db, october), 8800 - 4400);
      expect(summary.fileSpentCents, 4400);
      expect(
        summary.budgets.single.preview.after.spentCents,
        await ownerSpent(db, october),
      );
    });

    test('R19.6 unir de volta depois de marcar o importado: valem as partes '
        'do manual', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await reconciliation.setPairDeclined(bar, declined: true);
      await people.assign(bar, [PersonShare(bia, -2000)]);
      await reconciliation.setPairDeclined(bar, declined: false);
      final summary = await confirmation.summary(batchId);

      await confirmation.confirm(batchId);

      expect(await sharesByPerson(db, bar), {ana: -4000});
      expect(await sharesByPerson(db, manual), {ana: -4000});
      expect(await owedNow(db), {ana: 4000});
      expect(summary.fileSpentCents, 4000);
      expect(await batchOwnerSpent(batchId), 4000);
    });

    test('R19.6 manual sem partes: fica a marcação feita no importado '
        'antes de unir', () async {
      await launch(8000, barDay);
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await reconciliation.setPairDeclined(bar, declined: true);
      await people.assign(bar, [PersonShare(bia, -2000)]);
      await reconciliation.setPairDeclined(bar, declined: false);

      await confirmation.confirm(batchId);

      expect(await sharesByPerson(db, bar), {bia: -2000});
      expect(await owedNow(db), {bia: 2000});
    });

    test('R19.6 sem marcação nada é copiado', () async {
      final manual = (await launch(8000, barDay)).single;
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');

      await confirmation.confirm(batchId);

      expect((await row(manual)).reconciledWithId, bar);
      expect(await db.select(db.transactionShares).get(), isEmpty);
    });

    test('R19.6 três parcelas divididas absorvidas por uma compra à '
        'vista', () async {
      final manuals = await launch(
        12000,
        DateTime.utc(2026, 10, 15),
        installments: 3,
        shares: [PersonShare(ana, 6000)],
      );
      final batchId = await reconciled(cardCsv(['2026-10-15,Magalu,120.00']));
      final magalu = await imported(batchId, 'Magalu');
      final summary = await confirmation.summary(batchId);

      await confirmation.confirm(batchId);

      expect(await sharesByPerson(db, magalu), {ana: -6000});
      expect(await owedNow(db), {ana: 6000});
      expect(await ownerSpent(db, october), 6000);
      expect(summary.fileSpentCents, 6000);
      for (final id in manuals) {
        expect(await sharesByPerson(db, id), {ana: -2000});
      }
    });

    test('R19.6 duas pessoas em parcelas somam por pessoa', () async {
      await launch(
        12000,
        DateTime.utc(2026, 10, 15),
        installments: 3,
        shares: [PersonShare(ana, 6000), PersonShare(bia, 3000)],
      );
      final batchId = await reconciled(cardCsv(['2026-10-15,Magalu,120.00']));
      final magalu = await imported(batchId, 'Magalu');

      await confirmation.confirm(batchId);

      expect(await sharesByPerson(db, magalu), {ana: -6000, bia: -3000});
      expect(await owedNow(db), {ana: 6000, bia: 3000});
    });
  });

  group('R15.6 a categoria final decide as partes', () {
    Future<void> recognizedAsInvestment(String id) =>
        (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
          const TransactionsCompanion(categoryId: Value(investmentCategoryId)),
        );

    test('R15.6 R19.6 manual dividido vence o importado reconhecido como '
        'investimento', () async {
      await launch(8000, barDay, shares: [PersonShare(ana, 4000)]);
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await recognizedAsInvestment(bar);
      final summary = await confirmation.summary(batchId);

      await confirmation.confirm(batchId);

      expect((await row(bar)).categoryId, restaurants);
      expect(await sharesByPerson(db, bar), {ana: -4000});
      expect(await owedNow(db), {ana: 4000});
      expect(summary.fileSpentCents, 4000);
      expect(await batchOwnerSpent(batchId), 4000);
    });

    test('R15.6 manual em investimento tira a marcação feita no '
        'importado', () async {
      await launch(8000, barDay, categoryId: investmentCategoryId);
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await reconciliation.setPairDeclined(bar, declined: true);
      await people.assign(bar, [PersonShare(bia, -2000)]);
      await (db.update(db.transactions)..where((t) => t.id.equals(bar))).write(
        const TransactionsCompanion(sharesOneOff: Value(true)),
      );
      await reconciliation.setPairDeclined(bar, declined: false);
      final summary = await confirmation.summary(batchId);

      await confirmation.confirm(batchId);

      expect((await row(bar)).categoryId, investmentCategoryId);
      expect((await row(bar)).othersCents, 0);
      expect((await row(bar)).sharesOneOff, isFalse);
      expect(await sharesByPerson(db, bar), isEmpty);
      expect(await owedNow(db), isEmpty);
      expect(summary.fileSpentCents, 0);
      expect(await batchOwnerSpent(batchId), 0);
    });

    test(
      'R15.6 R19.5 parcela reconhecida como investimento não herda',
      () async {
        final first = await reconciled(
          cardCsv(['2026-10-12,Loja Sofa - Parcela 1/3,100.00']),
        );
        await confirmation.confirm(first);
        final one = (await repo.byBatch(first)).single.id;
        await people.assign(one, [PersonShare(ana, -5000)], andNext: true);
        final second = await reconciled(
          cardCsv([
            '2026-11-12,Loja Sofa - Parcela 2/3,100.00',
          ], name: 'fatura-2.csv'),
        );
        final two = (await repo.byBatch(second)).single.id;
        await recognizedAsInvestment(two);
        final summary = await confirmation.summary(second);

        await confirmation.confirm(second);

        expect(summary.inheritedShares, isEmpty);
        expect(await sharesByPerson(db, two), isEmpty);
        expect((await row(two)).othersCents, 0);
      },
    );
  });

  group('R15.6 "Todos" com manual conciliado que tem pessoa', () {
    test('R15.6 R7.2 passa, e separar devolve o manual como era', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await confirmation.confirm(batchId);
      await people.assign(bar, const []);

      await transactions.recategorize(
        bar,
        scope: ApplyScope.all,
        newCategoryId: investmentCategoryId,
      );

      expect((await row(bar)).categoryId, investmentCategoryId);
      expect((await row(manual)).categoryId, restaurants);

      await transactions.separate(bar);

      expect((await row(manual)).categoryId, restaurants);
      expect(await sharesByPerson(db, manual), {ana: -4000});
      expect((await row(manual)).othersCents, -4000);
      expect(await sharesByPerson(db, bar), isEmpty);
    });
  });

  group('R19.6 desfazer, excluir e separar', () {
    test('R11.11 desfazer o recebimento devolve o manual com as partes '
        'originais', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(tipFile);
      await confirmation.confirm(batchId);

      await history.undo(batchId);

      expect(await sharesByPerson(db, manual), {ana: -4000});
      expect((await row(manual)).othersCents, -4000);
      expect(await db.select(db.transactionShares).get(), hasLength(1));
      expect(await owedNow(db), {ana: 4000});
      expect(await ownerSpent(db, october), 4000);
    });

    test('R11.11 desfazer devolve as três parcelas com as partes '
        'originais', () async {
      final manuals = await launch(
        12000,
        DateTime.utc(2026, 10, 15),
        installments: 3,
        shares: [PersonShare(ana, 6000)],
      );
      final batchId = await reconciled(cardCsv(['2026-10-15,Magalu,120.00']));
      await confirmation.confirm(batchId);

      await history.undo(batchId);

      for (final id in manuals) {
        expect(await sharesByPerson(db, id), {ana: -2000});
      }
      expect(await owedNow(db), {ana: 6000});
    });

    test('R9.13 desfazer a exclusão do importado que absorveu um manual '
        'divido devolve tudo como estava', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(tipFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await confirmation.confirm(batchId);
      final manualBefore = await row(manual);
      final barBefore = await row(bar);
      final sharesBefore = await db.select(db.transactionShares).get();

      final deleted = await transactions.delete({bar});
      expect(await sharesByPerson(db, bar), isEmpty);
      expect(await owedNow(db), {ana: 4000});

      await transactions.restore(deleted);

      expect(await row(manual), manualBefore);
      expect(await row(bar), barBefore);
      expect(
        await db.select(db.transactionShares).get(),
        unorderedEquals(sharesBefore),
      );
      expect(await owedNow(db), {ana: 4400});
    });

    test('R11.10 separar não dobra a dívida', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await confirmation.confirm(batchId);
      expect(await owedNow(db), {ana: 4000});

      await transactions.separate(bar);

      expect(await sharesByPerson(db, bar), isEmpty);
      expect(await sharesByPerson(db, manual), {ana: -4000});
      expect(await owedNow(db), {ana: 4000});
    });

    test('R11.10 importado ajustado depois de confirmar perde tudo ao '
        'separar', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await confirmation.confirm(batchId);
      await people.assign(bar, [PersonShare(bia, -2000)]);

      await transactions.separate(bar);

      expect(await sharesByPerson(db, bar), isEmpty);
      expect(await sharesByPerson(db, manual), {ana: -4000});
      expect(await owedNow(db), {ana: 4000});
    });

    test(
      'R11.10 importado perdoado em parte perde o resto ao separar',
      () async {
        final manual = (await launch(
          8000,
          barDay,
          shares: [PersonShare(ana, 4000)],
        )).single;
        final batchId = await reconciled(barFile);
        final bar = await imported(batchId, 'PAG*BARDOZE');
        await confirmation.confirm(batchId);
        await insertManualEntry(
          db,
          id: 'pix',
          accountId: card,
          cents: 1000,
          date: DateTime.utc(2026, 10, 20),
          income: true,
        );
        await people.linkPayment('pix', ana);
        await people.waive(ana);
        expect(await sharesByPerson(db, bar), {ana: -1000});

        await transactions.separate(bar);

        expect(await sharesByPerson(db, bar), isEmpty);
        expect(await sharesByPerson(db, manual), {ana: -4000});
        expect(await owedNow(db), {ana: 3000});
      },
    );

    test('R19.5 R11.10 separar tira do importado a marca só esta', () async {
      final manuals = await launch(
        24000,
        DateTime.utc(2026, 10, 15),
        installments: 2,
        description: 'Loja X',
        shares: [PersonShare(ana, 6000)],
      );
      await people.assign(manuals[0], [PersonShare(ana, -3000)]);
      final batchId = await reconciled(
        cardCsv(['2026-10-15,Loja X 1/2,120.00']),
      );
      await confirmation.confirm(batchId);
      final imported = (await repo.byBatch(batchId)).single.id;
      expect((await row(imported)).sharesOneOff, isTrue);

      await transactions.separate(imported);

      expect((await row(imported)).sharesOneOff, isFalse);
      expect(await sharesByPerson(db, imported), isEmpty);
    });

    test('R11.10 manual sem partes: a marcação do importado fica', () async {
      await launch(8000, barDay);
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await confirmation.confirm(batchId);
      await people.assign(bar, [PersonShare(ana, -4000)]);

      await transactions.separate(bar);

      expect(await sharesByPerson(db, bar), {ana: -4000});
      expect(await owedNow(db), {ana: 4000});
    });

    test('R9.13 desfazer a exclusão com o manual em outra conta não dobra '
        'a dívida', () async {
      final manual = (await launch(
        8000,
        barDay,
        shares: [PersonShare(ana, 4000)],
      )).single;
      final batchId = await reconciled(barFile);
      final bar = await imported(batchId, 'PAG*BARDOZE');
      await confirmation.confirm(batchId);
      final deleted = await transactions.delete({bar});
      await transactions.editManual(
        manual,
        accountId: (await AccountsRepository(db).wallet()).id,
      );

      await transactions.restore(deleted);

      expect((await row(bar)).reconciledWithId, isNull);
      expect(await sharesByPerson(db, bar), isEmpty);
      expect(await sharesByPerson(db, manual), {ana: -4000});
      expect(await owedNow(db), {ana: 4000});
    });
  });

  group('R19.5 parcela seguinte do arquivo', () {
    test('R19.5 herda a divisão da parcela anterior', () async {
      final first = await reconciled(
        cardCsv(['2026-10-15,Loja X 1/10,120.00']),
      );
      await confirmation.confirm(first);
      final firstRow = (await repo.byBatch(first)).single;
      await people.assign(firstRow.id, [
        PersonShare(ana, -6000),
      ], andNext: true);

      final second = await reconciled(
        cardCsv(['2026-10-15,Loja X 2/10,120.00']),
      );
      final summary = await confirmation.summary(second);
      await confirmation.confirm(second);

      final secondRow = (await repo.byBatch(second)).single;
      expect(secondRow.installmentGroupId, firstRow.installmentGroupId);
      expect(await sharesByPerson(db, secondRow.id), {ana: -6000});
      expect(summary.fileSpentCents, 6000);
      expect((await row(secondRow.id)).othersCents, -6000);
      expect(await owedNow(db), {ana: 12000});
    });

    test('R19.5 anterior sem divisão não herda nada', () async {
      final first = await reconciled(
        cardCsv(['2026-10-15,Loja X 1/10,120.00']),
      );
      await confirmation.confirm(first);

      final second = await reconciled(
        cardCsv(['2026-10-15,Loja X 2/10,120.00']),
      );
      await confirmation.confirm(second);

      expect(await db.select(db.transactionShares).get(), isEmpty);
    });

    test('R19.5 tirar as partes de uma parcela não tira da seguinte', () async {
      final first = await confirmed('2026-10-15,Loja X 1/10,120.00');
      await people.assign(first, [PersonShare(ana, -6000)], andNext: true);
      final second = await confirmed('2026-11-15,Loja X 2/10,120.00');
      expect(await sharesByPerson(db, second), {ana: -6000});

      await people.assign(second, const []);
      final third = await confirmed('2026-12-15,Loja X 3/10,120.00');

      expect((await row(second)).sharesOneOff, isTrue);
      expect(await sharesByPerson(db, second), isEmpty);
      expect(await sharesByPerson(db, third), {ana: -6000});
    });

    test(
      'R19.5 só esta na primeira parcela: a seguinte vem sem partes',
      () async {
        final first = await confirmed('2026-10-15,Loja X 1/10,120.00');
        await people.assign(first, [PersonShare(ana, -6000)]);

        final second = await confirmed('2026-11-15,Loja X 2/10,120.00');

        expect(await sharesByPerson(db, second), isEmpty);
        expect((await row(second)).sharesOneOff, isFalse);
      },
    );

    test('R19.8 parcela perdoada não passa a divisão adiante', () async {
      final first = await confirmed('2026-10-15,Loja X 1/10,120.00');
      await people.assign(first, [PersonShare(ana, -6000)], andNext: true);
      final second = await confirmed('2026-11-15,Loja X 2/10,120.00');
      await insertManualEntry(
        db,
        id: 'pix',
        accountId: card,
        cents: 6000,
        date: DateTime.utc(2026, 10, 20),
        income: true,
      );
      await people.linkPayment('pix', ana);

      await people.waive(ana);
      final third = await confirmed('2026-12-15,Loja X 3/10,120.00');

      expect(await sharesByPerson(db, second), isEmpty);
      expect(await sharesByPerson(db, first), {ana: -6000});
      expect(await sharesByPerson(db, third), {ana: -6000});
    });

    test('R19.6 a marca de só esta passa do manual para o importado', () async {
      final manuals = await launch(
        12000,
        DateTime.utc(2026, 10, 15),
        installments: 3,
        description: 'Loja X',
      );
      await people.assign(manuals[1], [PersonShare(ana, -2000)]);
      final batchId = await reconciled(
        cardCsv(['2026-11-15,Loja X 2/3,40.00']),
      );
      final imported = (await repo.byBatch(batchId)).single.id;

      await confirmation.confirm(batchId);

      expect((await row(manuals[1])).reconciledWithId, imported);
      expect((await row(imported)).sharesOneOff, isTrue);
      expect(await sharesByPerson(db, imported), {ana: -2000});
    });

    test('R19.6 importado que casou com manual sem partes não herda', () async {
      final manuals = await launch(
        24000,
        DateTime.utc(2026, 10, 15),
        installments: 2,
        description: 'Loja X',
      );
      final first = await confirmed('2026-10-15,Loja X 1/2,120.00');
      await people.assign(first, [PersonShare(ana, -6000)], andNext: true);
      await PeopleRepository(db).replaceShares(manuals[1], const []);

      final batchId = await reconciled(
        cardCsv(['2026-11-15,Loja X 2/2,120.00']),
      );
      await confirmation.confirm(batchId);
      final second = (await repo.byBatch(batchId)).single.id;

      expect((await row(manuals[1])).reconciledWithId, second);
      expect(await sharesByPerson(db, second), isEmpty);
    });

    test('R19.5 esta e as próximas no importado segue o manual que ele '
        'absorveu', () async {
      final manuals = await launch(
        12000,
        DateTime.utc(2026, 10, 15),
        installments: 3,
        description: 'Loja X',
        shares: [PersonShare(ana, 6000)],
      );
      final batchId = await reconciled(
        cardCsv(['2026-10-15,Loja X 1/3,40.00']),
      );
      await confirmation.confirm(batchId);
      final imported = (await repo.byBatch(batchId)).single.id;
      expect((await row(manuals[0])).reconciledWithId, imported);

      await people.assign(imported, [PersonShare(ana, -1000)], andNext: true);

      expect(await sharesByPerson(db, manuals[1]), {ana: -1000});
      expect(await sharesByPerson(db, manuals[2]), {ana: -1000});
      expect(await sharesByPerson(db, manuals[0]), {ana: -2000});
      expect(await sharesByPerson(db, imported), {ana: -1000});
    });
  });

  group('R19.5 marcar antes de confirmar', () {
    Future<(String, String)> staged(String line) async {
      final batchId = await reconciled(cardCsv([line]));
      return (batchId, (await repo.byBatch(batchId)).single.id);
    }

    test('R19.5 só esta em staging continua depois de confirmar e a '
        'seguinte não herda', () async {
      final (batchId, first) = await staged('2026-10-15,Loja X 1/10,120.00');
      await people.assign(first, [PersonShare(ana, -6000)]);

      await confirmation.confirm(batchId);
      final second = await confirmed('2026-11-15,Loja X 2/10,120.00');

      expect((await row(first)).sharesOneOff, isTrue);
      expect(await sharesByPerson(db, first), {ana: -6000});
      expect(await sharesByPerson(db, second), isEmpty);
    });

    for (final andNext in [false, true]) {
      test('R19.5 parcela desmarcada em staging não herda da anterior '
          '(andNext: $andNext)', () async {
        final first = await confirmed('2026-10-15,Loja X 1/10,120.00');
        await people.assign(first, [PersonShare(ana, -6000)], andNext: true);
        final (batchId, second) = await staged('2026-11-15,Loja X 2/10,120.00');

        await people.assign(second, const [], andNext: andNext);
        final summary = await confirmation.summary(batchId);
        await confirmation.confirm(batchId);
        final third = await confirmed('2026-12-15,Loja X 3/10,120.00');

        expect(summary.inheritedShares, isEmpty);
        expect(summary.fileSpentCents, 12000);
        expect(await sharesByPerson(db, second), isEmpty);
        expect((await row(second)).sharesOneOff, isTrue);
        expect(await sharesByPerson(db, third), {ana: -6000});
      });
    }

    test('R19.5 esta e as próximas em staging: a seguinte herda', () async {
      final (batchId, first) = await staged('2026-10-15,Loja X 1/10,120.00');
      await people.assign(first, [PersonShare(ana, -6000)], andNext: true);

      await confirmation.confirm(batchId);
      final second = await confirmed('2026-11-15,Loja X 2/10,120.00');

      expect((await row(first)).sharesOneOff, isFalse);
      expect(await sharesByPerson(db, second), {ana: -6000});
    });

    test('R19.6 parcela desmarcada em staging recebe as partes do manual que '
        'absorve e deixa de ser só esta', () async {
      final manuals = await launch(
        24000,
        DateTime.utc(2026, 10, 15),
        installments: 2,
        description: 'Loja X',
        shares: [PersonShare(ana, 6000)],
      );
      final (batchId, bar) = await staged('2026-10-15,Loja X 1/2,120.00');
      await people.assign(bar, const []);

      await confirmation.confirm(batchId);

      expect((await row(manuals[0])).reconciledWithId, bar);
      expect(await sharesByPerson(db, bar), {ana: -3000});
      expect((await row(bar)).sharesOneOff, isFalse);
    });

    test('R19.5 a prévia informa as partes herdadas da parcela '
        'anterior', () async {
      final first = await confirmed('2026-10-15,Loja X 1/10,120.00');
      await people.assign(first, [PersonShare(ana, -6000)], andNext: true);
      final (batchId, second) = await staged('2026-11-15,Loja X 2/10,120.00');

      final summary = await confirmation.summary(batchId);

      expect(summary.inheritedShares, {
        second: [PersonShare(ana, -6000)],
      });
      expect(summary.inheritedShares.clear, throwsUnsupportedError);
      expect(summary.inheritedShares[second]!.clear, throwsUnsupportedError);
      expect(await sharesByPerson(db, second), isEmpty);
    });

    test('R19.6 a cópia do manual unido não conta como herdada', () async {
      await launch(8000, barDay, shares: [PersonShare(ana, 4000)]);
      final batchId = await reconciled(barFile);

      final summary = await confirmation.summary(batchId);

      expect(summary.inheritedShares, isEmpty);
    });
  });

  group('R19.5 desfazer a marcação', () {
    test('R19.5 desfazer esta e as próximas devolve também as seguintes do '
        'manual absorvido', () async {
      final manuals = await launch(
        12000,
        DateTime.utc(2026, 10, 15),
        installments: 3,
        description: 'Loja X',
        shares: [PersonShare(ana, 6000)],
      );
      await people.assign(manuals[2], [PersonShare(bia, -500)]);
      final imported = await confirmed('2026-10-15,Loja X 1/3,40.00');
      final ids = [imported, ...manuals];
      Future<List<(Map<String, int>, bool, int)>> state() async => [
        for (final id in ids)
          (
            await sharesByPerson(db, id),
            (await row(id)).sharesOneOff,
            (await row(id)).othersCents,
          ),
      ];
      final before = await state();

      final result = await people.assign(imported, [
        PersonShare(ana, -1000),
      ], andNext: true);
      expect(await sharesByPerson(db, manuals[2]), {ana: -1000});

      await people.undoAssign(result);

      final after = await state();
      for (final (i, expected) in before.indexed) {
        expect(after[i].$1, expected.$1);
        expect(after[i].$2, expected.$2);
        expect(after[i].$3, expected.$3);
      }
    });
  });

  group('R19.6 confirmação atômica', () {
    test(
      'R19.6 falha ao gravar as partes não deixa nada pela metade',
      () async {
        final manual = (await launch(
          8000,
          barDay,
          shares: [PersonShare(ana, 4000)],
        )).single;
        final batchId = await reconciled(tipFile);
        final bar = await imported(batchId, 'PAG*BARDOZE');
        final manualBefore = await row(manual);
        final barBefore = await row(bar);
        await db.customStatement(
          'CREATE TRIGGER boom BEFORE INSERT ON transaction_shares '
          "WHEN NEW.transaction_id = '$bar' "
          "BEGIN SELECT RAISE(ABORT, 'boom'); END",
        );

        await expectLater(confirmation.confirm(batchId), throwsA(anything));

        expect(await row(manual), manualBefore);
        expect(await row(bar), barBefore);
        expect(await db.select(db.transactionShares).get(), hasLength(1));
        expect(await owedNow(db), {ana: 4000});
      },
    );
  });
}
