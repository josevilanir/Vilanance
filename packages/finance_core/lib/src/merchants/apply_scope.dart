import 'package:meta/meta.dart';

import '../transactions/transaction_enums.dart';
import 'merchant_normalizer.dart';
import 'merchant_rule.dart';

/// Opções do diálogo D01 (R7.2).
enum ApplyScope { onlyThis, thisAndFuture, all }

/// O mínimo de um lançamento para decidir o alcance de uma correção.
@immutable
class RecategorizationTarget {
  const RecategorizationTarget({
    required this.id,
    required this.cleanDescription,
    required this.status,
    this.originalDescription,
    this.batchId,
  });

  final String id;
  final String cleanDescription;
  final String? originalDescription;
  final RecordStatus status;
  final String? batchId;
}

/// Regra a criar (R7.2 "Este e os próximos"/"Todos", R7.5).
@immutable
class RuleProposal {
  const RuleProposal({
    required this.pattern,
    required this.matchType,
    required this.origin,
    this.cleanName,
    this.categoryId,
  });

  final String pattern;
  final RuleMatchType matchType;
  final RuleOrigin origin;
  final String? cleanName;
  final String? categoryId;
}

@immutable
class RecategorizationPlan {
  const RecategorizationPlan(this.transactionIds, this.rule);

  /// Lançamentos que recebem o novo nome/categoria agora.
  final Set<String> transactionIds;

  /// Regra a criar; nula em "Só este".
  final RuleProposal? rule;
}

/// R7.2: o que muda ao corrigir nome/categoria de [target].
///
/// - Só este: apenas ele.
/// - Este e os próximos: ele + uma regra; no wizard, também os itens do mesmo
///   lote com a mesma descrição limpa.
/// - Todos: o anterior + os confirmados com a mesma descrição limpa.
///
/// [others] é onde procurar os afetados (o app passa os da mesma descrição).
RecategorizationPlan planRecategorization({
  required RecategorizationTarget target,
  required ApplyScope scope,
  required Iterable<RecategorizationTarget> others,
  String? newCleanName,
  String? newCategoryId,
}) {
  if (scope == ApplyScope.onlyThis) {
    return RecategorizationPlan({target.id}, null);
  }
  final key = normalizeDescription(target.cleanDescription);
  bool sameMerchant(RecategorizationTarget t) =>
      normalizeDescription(t.cleanDescription) == key;

  final ids = {target.id};
  for (final other in others.where(sameMerchant)) {
    final inSameBatch =
        target.batchId != null && other.batchId == target.batchId;
    final confirmed = other.status == RecordStatus.confirmed;
    if (inSameBatch || (scope == ApplyScope.all && confirmed)) {
      ids.add(other.id);
    }
  }
  final source = target.originalDescription ?? target.cleanDescription;
  return RecategorizationPlan(
    ids,
    RuleProposal(
      pattern: merchantCore(source),
      matchType: RuleMatchType.exact,
      origin: RuleOrigin.user,
      cleanName: newCleanName,
      categoryId: newCategoryId,
    ),
  );
}

/// Quantos lançamentos o D01 anuncia para "Todos" (R7.2).
int countAffectedByAll(
  RecategorizationTarget target,
  Iterable<RecategorizationTarget> others,
) => planRecategorization(
  target: target,
  scope: ApplyScope.all,
  others: others,
).transactionIds.length;
