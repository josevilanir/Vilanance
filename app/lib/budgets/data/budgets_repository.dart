import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';

class BudgetsRepository {
  BudgetsRepository(this._db);

  final AppDatabase _db;

  Future<List<Budget>> all() async =>
      (await _db.select(_db.budgets).get()).map(_toBudget).toList();

  Stream<List<Budget>> watchAll() => _db
      .select(_db.budgets)
      .watch()
      .map((rows) => rows.map(_toBudget).toList());

  Future<void> insert(Budget budget) =>
      _db.into(_db.budgets).insert(_toCompanion(budget));

  /// R10.6: grava o resultado de `replaceBudget` numa transação só.
  Future<void> applyReplacement({
    Budget? closed,
    String? removedId,
    required Budget created,
  }) => _db.transaction(() async {
    await applyClosing(closed: closed, removedId: removedId);
    await _db.into(_db.budgets).insert(_toCompanion(created));
  });

  /// Grava um teto encerrado (R3.4, R10.6) ou remove um que nunca valeu.
  Future<void> applyClosing({Budget? closed, String? removedId}) =>
      _db.transaction(() async {
        if (closed != null) {
          await _db
              .into(_db.budgets)
              .insertOnConflictUpdate(_toCompanion(closed));
        }
        if (removedId != null) {
          await (_db.delete(
            _db.budgets,
          )..where((b) => b.id.equals(removedId))).go();
        }
      });
}

Budget _toBudget(BudgetRow r) => Budget(
  id: r.id,
  categoryId: r.categoryId,
  kind: r.kind,
  basisPoints: r.basisPoints,
  amountCents: r.amountCents,
  validFrom: r.validFrom,
  validUntil: r.validUntil,
);

BudgetsCompanion _toCompanion(Budget b) => BudgetsCompanion.insert(
  id: b.id,
  categoryId: b.categoryId,
  kind: b.kind,
  basisPoints: Value(b.basisPoints),
  amountCents: Value(b.amountCents),
  validFrom: b.validFrom,
  validUntil: Value(b.validUntil),
);
