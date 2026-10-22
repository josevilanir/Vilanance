import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';

class CategoriesRepository {
  CategoriesRepository(this._db);

  final AppDatabase _db;

  Stream<List<CategoryRow>> watchActive() =>
      (_db.select(_db.categories)
            ..where((c) => c.archived.equals(false))
            ..orderBy([(c) => OrderingTerm(expression: c.createdAt)]))
          .watch();

  Future<List<CategoryRow>> all() => _db.select(_db.categories).get();

  /// Inclui as arquivadas: o que já foi lançado nelas continua com o nome.
  Stream<List<CategoryRow>> watchAll() => (_db.select(
    _db.categories,
  )..orderBy([(c) => OrderingTerm(expression: c.createdAt)])).watch();

  Future<CategoryRow?> byId(String id) => (_db.select(
    _db.categories,
  )..where((c) => c.id.equals(id))).getSingleOrNull();

  /// Id de cada categoria de sistema da §6, para regras de sistema e R7.4.
  Future<Map<SystemCategory, String>> systemIds() async {
    final rows = await (_db.select(
      _db.categories,
    )..where((c) => c.systemKey.isNotNull())).get();
    return {for (final r in rows) r.systemKey!: r.id};
  }

  /// R3.1 / R11.9: ids das categorias acompanhadas.
  Future<Set<String>> trackedIds() async {
    final rows = await (_db.select(
      _db.categories,
    )..where((c) => c.tracked.equals(true) & c.archived.equals(false))).get();
    return rows.map((r) => r.id).toSet();
  }

  Future<void> setTracked(String id, {required bool tracked}) =>
      (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(tracked: Value(tracked)),
      );
}
