import 'package:meta/meta.dart';

import '../merchants/apply_scope.dart';
import '../merchants/bank_descriptor.dart';
import '../merchants/merchant_normalizer.dart';
import '../merchants/merchant_rule.dart';
import '../transactions/transaction_enums.dart';
import 'reconciliation_models.dart';

/// R11.6: o que fica depois de unir um par. O lançamento que permanece é o
/// importado; valor, data, conta, fatura, parcela e descrição original vêm
/// dele. Descrição limpa, categoria e observação vêm do manual.
@immutable
class MergedPair {
  const MergedPair({
    required this.importedId,
    required this.manualId,
    required this.kind,
    required this.cleanDescription,
    this.categoryId,
    this.note,
  });

  final String importedId;

  /// O manual não é apagado: fica `reconciled`, fora das somas, apontando para
  /// o importado (`conciliadoComId`).
  final String manualId;
  final PairKind kind;
  final String cleanDescription;
  final String? categoryId;
  final String? note;
}

MergedPair mergePair(ReconciliationPair pair) => MergedPair(
  importedId: pair.imported.id,
  manualId: pair.manual.id,
  kind: pair.kind,
  cleanDescription: pair.manual.cleanDescription,
  categoryId: pair.manual.categoryId,
  note: pair.manual.note,
);

/// R11.7: "Ajuste de + R$ 2,50 em 3 lançamentos".
@immutable
class AmountAdjustments {
  const AmountAdjustments(this.count, this.totalCents);

  final int count;

  /// Positivo: o banco cobrou mais do que foi lançado.
  final int totalCents;
}

AmountAdjustments summarizeAdjustments(Iterable<ReconciliationPair> pairs) {
  var count = 0;
  var total = 0;
  for (final pair in pairs) {
    if (pair.spendDifferenceCents == 0) continue;
    count++;
    total += pair.spendDifferenceCents;
  }
  return AmountAdjustments(count, total);
}

/// R7.5: uma regra "descrição original do banco → descrição limpa e categoria
/// do manual" por estabelecimento, se nenhuma regra do usuário já cobrir.
List<RuleProposal> proposeLearnedRules(
  Iterable<ReconciliationPair> pairs,
  Iterable<MerchantRule> existingRules,
) {
  final userRules = existingRules.where((r) => r.isUserLevel).toList();
  final proposals = <String, RuleProposal>{};
  for (final pair in pairs) {
    if (pair.kind == PairKind.linked) continue;
    final original = pair.imported.originalDescription;
    final normalized = normalizeDescription(original);
    final pattern = parseBankDescriptor(normalized) == null
        ? normalized
        : merchantCore(original);
    if (pattern.isEmpty || proposals.containsKey(pattern)) continue;
    if (userRules.any((r) => r.matches(original))) continue;
    proposals[pattern] = RuleProposal(
      pattern: pattern,
      matchType: RuleMatchType.exact,
      origin: RuleOrigin.learned,
      cleanName: pair.manual.cleanDescription,
      categoryId: pair.manual.categoryId,
    );
  }
  return proposals.values.toList();
}

/// R11.10: ao separar um par, o manual volta a `notFound` se a data esperada
/// dele está dentro do período do lote do importado; senão, a `awaiting`.
ReconciliationStatus statusAfterUnpair(
  ManualEntry manual,
  BatchPeriod period,
) => period.contains(manual.expectedDate)
    ? ReconciliationStatus.notFound
    : ReconciliationStatus.awaiting;

/// R11.8: destino de um manual aberto que ficou sem par num lote. Depois do
/// fim do período continua `awaiting` (é o caso normal das compras depois do
/// fechamento); dentro do período vira `notFound`; antes do início, nulo —
/// o lote não diz nada sobre ele.
ReconciliationStatus? unpairedOutcome(ManualEntry manual, BatchPeriod period) {
  final expected = manual.expectedDate;
  if (period.isAfterEnd(expected)) return ReconciliationStatus.awaiting;
  if (period.contains(expected)) return ReconciliationStatus.notFound;
  return null;
}
