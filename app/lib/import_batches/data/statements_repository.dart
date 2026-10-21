import '../../database/app_database.dart';

/// Fatura (§4 Statement): o total impresso que a Etapa 2 confere.
class StatementsRepository {
  StatementsRepository(this._db);

  final AppDatabase _db;

  Future<StatementRow?> byId(String id) => (_db.select(
    _db.statements,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<void> upsert(StatementsCompanion statement) =>
      _db.into(_db.statements).insertOnConflictUpdate(statement);
}
