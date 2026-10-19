import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';
import '../../database/converters.dart';

class TransactionsRepository {
  TransactionsRepository(this._db);

  final AppDatabase _db;

  Future<void> insertAll(List<TransactionsCompanion> rows) =>
      _db.batch((b) => b.insertAll(_db.transactions, rows));

  Future<TransactionRow?> byId(String id) => (_db.select(
    _db.transactions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Tudo que tem competência em [month], já como o domínio enxerga.
  /// Staging e conciliados vêm junto: quem decide o que conta é
  /// `summarizeMonth` (§5.2), nunca a consulta.
  Future<List<LedgerEntry>> ledgerFor(YearMonth month) async =>
      (await _monthQuery(month).get()).map(toLedgerEntry).toList();

  Stream<List<LedgerEntry>> watchLedgerFor(YearMonth month) => _monthQuery(
    month,
  ).watch().map((rows) => rows.map(toLedgerEntry).toList());

  /// R11.1: manuais abertos (`awaiting`/`notFound`) da conta.
  Future<List<ManualEntry>> openManuals(String accountId) async {
    final rows =
        await (_db.select(_db.transactions)..where(
              (t) =>
                  t.accountId.equals(accountId) &
                  t.origin.equalsValue(TransactionOrigin.manual) &
                  t.reconciliationStatus.isInValues([
                    ReconciliationStatus.awaiting,
                    ReconciliationStatus.notFound,
                  ]),
            ))
            .get();
    return rows.map(toManualEntry).toList();
  }

  Future<List<TransactionRow>> byBatch(String batchId) => (_db.select(
    _db.transactions,
  )..where((t) => t.batchId.equals(batchId))).get();

  /// Manuais que importados de [importedIds] absorveram (R11.11).
  Future<List<TransactionRow>> manualsAbsorbedBy(Set<String> importedIds) =>
      (_db.select(_db.transactions)..where(
            (t) =>
                t.origin.equalsValue(TransactionOrigin.manual) &
                t.reconciledWithId.isIn(importedIds),
          ))
          .get();

  Future<void> updateReconciliation(
    String id, {
    required ReconciliationStatus? status,
    String? reconciledWithId,
    PairKind? pairKind,
  }) => (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
    TransactionsCompanion(
      reconciliationStatus: Value(status),
      reconciledWithId: Value(reconciledWithId),
      pairKind: Value(pairKind),
    ),
  );

  Future<void> update(String id, TransactionsCompanion changes) => (_db.update(
    _db.transactions,
  )..where((t) => t.id.equals(id))).write(changes);

  Future<int> deleteByIds(Set<String> ids) =>
      (_db.delete(_db.transactions)..where((t) => t.id.isIn(ids))).go();

  SimpleSelectStatement<$TransactionsTable, TransactionRow> _monthQuery(
    YearMonth month,
  ) => _db.select(
    _db.transactions,
  )..where((t) => t.competence.equals(const YearMonthConverter().toSql(month)));
}

LedgerEntry toLedgerEntry(TransactionRow r) => LedgerEntry(
  id: r.id,
  accountId: r.accountId,
  competence: r.competence,
  amountCents: r.amountCents,
  type: r.type,
  origin: r.origin,
  recordStatus: r.recordStatus,
  reconciliationStatus: r.reconciliationStatus,
  categoryId: r.categoryId,
  merchant: r.cleanDescription,
  ownTransfer: r.ownTransfer,
);

ManualEntry toManualEntry(TransactionRow r) => ManualEntry(
  id: r.id,
  accountId: r.accountId,
  date: r.purchaseDate,
  amountCents: r.amountCents,
  status: r.reconciliationStatus ?? ReconciliationStatus.none,
  createdAt: r.createdAt,
  cleanDescription: r.cleanDescription,
  categoryId: r.categoryId,
  note: r.note,
  installment: _installmentOf(r),
  installmentGroupId: r.installmentGroupId,
);

Installment? _installmentOf(TransactionRow r) =>
    r.installmentNumber == null || r.installmentTotal == null
    ? null
    : Installment(r.installmentNumber!, r.installmentTotal!);
