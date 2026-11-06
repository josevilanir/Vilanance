import 'package:drift/drift.dart';

import '../../database/app_database.dart';

/// Fatura (§4 Statement): o total impresso que o resultado confere.
class StatementsRepository {
  StatementsRepository(this._db);

  final AppDatabase _db;

  Future<StatementRow?> byId(String id) => (_db.select(
    _db.statements,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<void> upsert(StatementsCompanion statement) =>
      _db.into(_db.statements).insertOnConflictUpdate(statement);

  /// T08: faturas do cartão com algum lote confirmado (as de lote desfeito ou
  /// descartado não aparecem), da mais recente para a mais antiga.
  Future<List<StatementRow>> confirmedFor(String accountId) {
    final confirmed = _db.selectOnly(_db.importBatches)
      ..addColumns([_db.importBatches.statementId])
      ..where(
        _db.importBatches.status.equalsValue(BatchStatus.confirmed) &
            _db.importBatches.statementId.isNotNull(),
      );
    return (_db.select(_db.statements)
          ..where(
            (s) => s.accountId.equals(accountId) & s.id.isInQuery(confirmed),
          )
          ..orderBy([(s) => OrderingTerm.desc(s.referenceMonth)]))
        .get();
  }

  /// O que muda o detalhe do cartão.
  Stream<void> watchStatementInputs() => _db.tableUpdates(
    TableUpdateQuery.onAllTables([
      _db.statements,
      _db.importBatches,
      _db.transactions,
    ]),
  );
}
