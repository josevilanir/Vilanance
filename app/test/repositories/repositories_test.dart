import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/data/import_batches_repository.dart';
import 'package:vilanance/merchant_rules/data/merchant_rules_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/test_database.dart';

final oct = YearMonth(2026, 10);
final now = DateTime.utc(2026, 10, 19, 12);

void main() {
  late AppDatabase db;
  late AccountsRepository accounts;
  late CategoriesRepository categories;
  late TransactionsRepository transactions;
  late ImportBatchesRepository batches;
  late String card;
  late String leisure;

  setUp(() async {
    db = openTestDatabase();
    accounts = AccountsRepository(db);
    categories = CategoriesRepository(db);
    transactions = TransactionsRepository(db);
    batches = ImportBatchesRepository(db);
    card = await accounts.create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: now,
    );
    leisure = (await categories.systemIds())[SystemCategory.leisure]!;
  });
  tearDown(() => db.close());

  TransactionsCompanion tx(
    String id,
    int cents, {
    TransactionOrigin origin = TransactionOrigin.manual,
    ReconciliationStatus? status = ReconciliationStatus.awaiting,
    RecordStatus record = RecordStatus.confirmed,
    String? batchId,
    String? reconciledWith,
    DateTime? date,
    Installment? installment,
  }) {
    final purchase = date ?? DateTime.utc(2026, 10, 4);
    return TransactionsCompanion.insert(
      id: id,
      accountId: card,
      batchId: Value(batchId),
      origin: origin,
      purchaseDate: purchase,
      competence: competenceOf(purchase, installment: installment),
      cleanDescription: 'Cinema',
      amountCents: -cents,
      type: TransactionType.purchase,
      categoryId: Value(leisure),
      installmentNumber: Value(installment?.number),
      installmentTotal: Value(installment?.total),
      recordStatus: record,
      reconciliationStatus: Value(status),
      reconciledWithId: Value(reconciledWith),
      createdAt: now,
    );
  }

  group('AccountsRepository', () {
    test('lista Carteira e cartão; arquivar esconde', () async {
      expect(await accounts.active(), hasLength(2));
      await accounts.archive(card);
      final active = await accounts.active();
      expect(active.single.kind, AccountKind.wallet);
    });
  });

  group('CategoriesRepository', () {
    test('trackedIds acompanha o interruptor (R3.1)', () async {
      expect(await categories.trackedIds(), contains(leisure));
      await categories.setTracked(leisure, tracked: false);
      expect(await categories.trackedIds(), isNot(contains(leisure)));
    });
  });

  group('TransactionsRepository', () {
    test('ledger do mês respeita a competência gravada (R1.3)', () async {
      await transactions.insertAll([
        tx('a', 3750),
        tx('p2', 12000, installment: Installment(2, 10)),
      ]);
      final october = await transactions.ledgerFor(oct);
      expect(october.map((e) => e.id), ['a']);
      final november = await transactions.ledgerFor(YearMonth(2026, 11));
      expect(november.map((e) => e.id), ['p2']);
    });

    test('a soma do mês ignora staging e manual conciliado', () async {
      await batches.insert(
        ImportBatchesCompanion.insert(
          id: 'lote',
          accountId: Value(card),
          fileName: 'fatura.csv',
          fileHash: 'h',
          format: 'nubankCardCsv',
          status: BatchStatus.staging,
          createdAt: now,
        ),
      );
      await transactions.insertAll([
        tx(
          'm',
          3750,
          status: ReconciliationStatus.reconciled,
          reconciledWith: 'i',
        ),
        tx(
          'i',
          3750,
          origin: TransactionOrigin.imported,
          status: null,
          batchId: 'lote',
          reconciledWith: 'm',
        ),
        tx(
          's',
          9900,
          origin: TransactionOrigin.imported,
          status: null,
          batchId: 'lote',
          record: RecordStatus.staging,
        ),
      ]);
      final summary = summarizeMonth(oct, await transactions.ledgerFor(oct));
      expect(summary.spentCents, 3750);
    });

    test('openManuals traz só aguardando e não encontrado (R11.1)', () async {
      await transactions.insertAll([
        tx('wait', 100),
        tx('nf', 200, status: ReconciliationStatus.notFound),
        tx('done', 300, status: ReconciliationStatus.reconciled),
        tx('imp', 400, origin: TransactionOrigin.imported, status: null),
      ]);
      final open = await transactions.openManuals(card);
      expect(open.map((m) => m.id).toSet(), {'wait', 'nf'});
      expect(open.firstWhere((m) => m.id == 'wait').amountCents, -100);
    });

    test('updateReconciliation e manualsAbsorbedBy (R11.6, R11.11)', () async {
      await transactions.insertAll([
        tx('m', 3750),
        tx('i', 3750, origin: TransactionOrigin.imported, status: null),
      ]);
      await transactions.updateReconciliation(
        'm',
        status: ReconciliationStatus.reconciled,
        reconciledWithId: 'i',
        pairKind: PairKind.automatic,
      );
      final absorbed = await transactions.manualsAbsorbedBy({'i'});
      expect(absorbed.single.id, 'm');
      expect(absorbed.single.pairKind, PairKind.automatic);
    });

    test('datas voltam como UTC do mesmo dia', () async {
      await transactions.insertAll([
        tx('a', 1, date: DateTime.utc(2026, 10, 31)),
      ]);
      final row = await transactions.byId('a');
      expect(row!.purchaseDate, DateTime.utc(2026, 10, 31));
      expect(row.purchaseDate.isUtc, isTrue);
    });
  });

  group('ImportBatchesRepository', () {
    ImportBatchesCompanion batch(String id, BatchStatus status, DateTime end) =>
        ImportBatchesCompanion.insert(
          id: id,
          accountId: Value(card),
          fileName: '$id.csv',
          fileHash: 'hash-$id',
          format: 'nubankCardCsv',
          status: status,
          periodStart: Value(DateTime.utc(2026, 9, 26)),
          periodEnd: Value(end),
          createdAt: now,
        );

    test('R4.7 / R5.1 / R12.1', () async {
      await batches.insert(
        batch('set', BatchStatus.confirmed, DateTime.utc(2026, 9, 25)),
      );
      await batches.insert(
        batch('out', BatchStatus.confirmed, DateTime.utc(2026, 10, 25)),
      );
      await batches.insert(
        batch('undone', BatchStatus.undone, DateTime.utc(2026, 11, 25)),
      );
      await batches.insert(
        batch('novo', BatchStatus.staging, DateTime.utc(2026, 11, 25)),
      );

      expect((await batches.staging())!.id, 'novo');
      expect(await batches.confirmedWithHash('hash-out'), isNotNull);
      expect(await batches.confirmedWithHash('hash-undone'), isNull);
      expect(
        coverageByAccount(await batches.confirmedPeriods())[card],
        DateTime.utc(2026, 10, 25),
      );
    });
  });

  group('MerchantRulesRepository', () {
    test('grava proposta e devolve regra do domínio', () async {
      final repo = MerchantRulesRepository(db);
      await repo.insert(
        RuleProposal(
          pattern: 'PAG*BARDOZE',
          matchType: RuleMatchType.exact,
          origin: RuleOrigin.learned,
          cleanName: 'Bar do Zé',
          categoryId: leisure,
        ),
        now: now,
      );
      final rules = await repo.userRules();
      final resolved = resolveMerchant('PAG*BARDOZE', rules);
      expect(resolved.cleanName, 'Bar do Zé');
      expect(resolved.categoryId, leisure);
    });
  });

  group('BudgetsRepository', () {
    test('R10.6 grava a troca de teto sem reescrever o passado', () async {
      final repo = BudgetsRepository(db);
      final current = Budget(
        id: 'old',
        categoryId: leisure,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      );
      await repo.insert(current);
      final change = replaceBudget(
        current,
        Budget(
          id: 'new',
          categoryId: leisure,
          kind: BudgetKind.percentOfIncome,
          basisPoints: 1000,
          validFrom: oct,
        ),
        oct,
      );
      await repo.applyReplacement(
        closed: change.closed,
        removedId: change.removedId,
        created: change.created,
      );
      final all = await repo.all();
      expect(activeBudget(leisure, YearMonth(2026, 9), all)!.id, 'old');
      expect(activeBudget(leisure, oct, all)!.id, 'new');
    });
  });

  group('SettingsRepository', () {
    test('atualiza a linha única', () async {
      final repo = SettingsRepository(db);
      await repo.update(
        const AppSettingsCompanion(
          discreetMode: Value(true),
          referenceIncomeCents: Value(450000),
        ),
      );
      final settings = await repo.get();
      expect(settings.discreetMode, isTrue);
      expect(settings.referenceIncomeCents, 450000);
    });
  });
}
