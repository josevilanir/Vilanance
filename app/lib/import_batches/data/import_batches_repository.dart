import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';

class ImportBatchesRepository {
  ImportBatchesRepository(this._db);

  final AppDatabase _db;

  Future<void> insert(ImportBatchesCompanion batch) =>
      _db.into(_db.importBatches).insert(batch);

  Future<ImportBatchRow?> byId(String id) => (_db.select(
    _db.importBatches,
  )..where((b) => b.id.equals(id))).getSingleOrNull();

  /// R4.7: só existe um lote em staging por vez.
  Future<ImportBatchRow?> staging() => (_db.select(
    _db.importBatches,
  )..where((b) => b.status.equalsValue(BatchStatus.staging))).getSingleOrNull();

  Stream<ImportBatchRow?> watchById(String id) => (_db.select(
    _db.importBatches,
  )..where((b) => b.id.equals(id))).watchSingleOrNull();

  Stream<ImportBatchRow?> watchStaging() =>
      (_db.select(_db.importBatches)
            ..where((b) => b.status.equalsValue(BatchStatus.staging)))
          .watchSingleOrNull();

  /// R5.1: lote confirmado com o mesmo arquivo.
  Future<ImportBatchRow?> confirmedWithHash(String hash) =>
      (_db.select(_db.importBatches)
            ..where(
              (b) =>
                  b.fileHash.equals(hash) &
                  b.status.equalsValue(BatchStatus.confirmed),
            )
            ..limit(1))
          .getSingleOrNull();

  /// R12.1: fins de período dos lotes confirmados.
  Future<List<ConfirmedBatchPeriod>> confirmedPeriods() async {
    final rows =
        await (_db.select(_db.importBatches)..where(
              (b) =>
                  b.status.equalsValue(BatchStatus.confirmed) &
                  b.accountId.isNotNull() &
                  b.periodEnd.isNotNull(),
            ))
            .get();
    return [
      for (final r in rows) ConfirmedBatchPeriod(r.accountId!, r.periodEnd!),
    ];
  }

  /// Avisa quando algo que muda a cobertura (R12) foi gravado: lotes ou
  /// contas.
  Stream<void> watchCoverageInputs() => _db.tableUpdates(
    TableUpdateQuery.onAllTables([_db.importBatches, _db.accounts]),
  );

  /// T11: avisa quando um lote ou as linhas dele mudaram.
  Stream<void> watchHistoryInputs() => _db.tableUpdates(
    TableUpdateQuery.onAllTables([_db.importBatches, _db.transactions]),
  );

  Future<List<ImportBatchRow>> history() =>
      (_db.select(_db.importBatches)..orderBy([
            (b) =>
                OrderingTerm(expression: b.createdAt, mode: OrderingMode.desc),
          ]))
          .get();

  Future<void> update(String id, ImportBatchesCompanion changes) => (_db.update(
    _db.importBatches,
  )..where((b) => b.id.equals(id))).write(changes);
}
