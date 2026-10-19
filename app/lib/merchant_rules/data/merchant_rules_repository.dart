import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:uuid/uuid.dart';

import '../../database/app_database.dart';

class MerchantRulesRepository {
  MerchantRulesRepository(this._db, {Uuid uuid = const Uuid()}) : _uuid = uuid;

  final AppDatabase _db;
  final Uuid _uuid;

  /// Regras do usuário e aprendidas. As de sistema vêm de
  /// `systemMerchantRules`, no código.
  Future<List<MerchantRule>> userRules() async {
    final rows = await _db.select(_db.merchantRules).get();
    return rows.map(_toRule).toList();
  }

  Future<String> insert(RuleProposal proposal, {DateTime? now}) async {
    final id = _uuid.v4();
    await _db
        .into(_db.merchantRules)
        .insert(
          MerchantRulesCompanion.insert(
            id: id,
            pattern: proposal.pattern,
            matchType: proposal.matchType,
            cleanName: Value(proposal.cleanName),
            categoryId: Value(proposal.categoryId),
            origin: proposal.origin,
            createdAt: (now ?? DateTime.now()).toUtc(),
          ),
        );
    return id;
  }

  /// R7.3: excluir regra não altera lançamentos.
  Future<void> delete(String id) =>
      (_db.delete(_db.merchantRules)..where((r) => r.id.equals(id))).go();
}

MerchantRule _toRule(MerchantRuleRow r) => MerchantRule(
  id: r.id,
  pattern: r.pattern,
  matchType: r.matchType,
  origin: r.origin,
  createdAt: r.createdAt,
  cleanName: r.cleanName,
  categoryId: r.categoryId,
  priority: r.priority,
);
