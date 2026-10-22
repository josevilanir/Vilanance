import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../data/merchant_rules_repository.dart';

/// Pedido que a regra não aceita. A tela já evita; isto é a garantia.
class RuleRejected implements Exception {
  const RuleRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Regras do usuário e aprendidas (§4 MerchantRule).
final userRulesProvider = StreamProvider<List<MerchantRule>>(
  (ref) => ref.watch(merchantRulesRepositoryProvider).watchUserRules(),
);

/// T10: editar e excluir regras do usuário. As de sistema vêm do código e
/// não mudam. Nada disso reescreve lançamentos já gravados (R7.3): a regra
/// vale para os próximos.
class MerchantRulesService {
  MerchantRulesService(this._rules);

  final MerchantRulesRepository _rules;

  Future<void> update(
    String id, {
    required String pattern,
    required RuleMatchType matchType,
    String? cleanName,
    String? categoryId,
  }) async {
    if (await _rules.byId(id) == null) {
      throw RuleRejected('Regra $id não existe');
    }
    if (normalizeDescription(pattern).isEmpty) {
      throw const RuleRejected('Informe o texto do estabelecimento');
    }
    final name = cleanName?.trim();
    final hasName = name != null && name.isNotEmpty;
    if (!hasName && categoryId == null) {
      throw const RuleRejected('A regra precisa de um nome ou uma categoria');
    }
    await _rules.update(
      id,
      MerchantRulesCompanion(
        pattern: Value(pattern.trim()),
        matchType: Value(matchType),
        cleanName: Value(hasName ? name : null),
        categoryId: Value(categoryId),
      ),
    );
  }

  /// R7.3: excluir regra não altera lançamentos.
  Future<void> delete(String id) => _rules.delete(id);
}

final merchantRulesServiceProvider = Provider(
  (ref) => MerchantRulesService(ref.watch(merchantRulesRepositoryProvider)),
);
