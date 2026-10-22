import 'package:meta/meta.dart';

import '../calendar/year_month.dart';

/// R10.2.
enum BudgetKind { percentOfIncome, fixedAmount }

/// Teto mensal de uma categoria acompanhada (§4 Budget, R10.1).
@immutable
class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.kind,
    required this.validFrom,
    this.basisPoints,
    this.amountCents,
    this.validUntil,
  }) : assert(
         kind == BudgetKind.percentOfIncome
             ? basisPoints != null
             : amountCents != null,
         'percentual exige basisPoints; valor fixo exige amountCents',
       );

  final String id;
  final String categoryId;
  final BudgetKind kind;

  /// Percentual em centésimos de ponto (12,5% = 1250).
  final int? basisPoints;
  final int? amountCents;

  /// R10.6: vigência por mês.
  final YearMonth validFrom;
  final YearMonth? validUntil;

  bool isActiveIn(YearMonth month) =>
      !month.isBefore(validFrom) &&
      (validUntil == null || !month.isAfter(validUntil!));

  Budget closedAt(YearMonth lastMonth) => Budget(
    id: id,
    categoryId: categoryId,
    kind: kind,
    basisPoints: basisPoints,
    amountCents: amountCents,
    validFrom: validFrom,
    validUntil: lastMonth,
  );
}

/// O teto vigente da categoria no mês, se houver (um ativo por categoria).
Budget? activeBudget(
  String categoryId,
  YearMonth month,
  Iterable<Budget> budgets,
) {
  for (final b in budgets) {
    if (b.categoryId == categoryId && b.isActiveIn(month)) return b;
  }
  return null;
}

/// R10.6: alterar um teto encerra o atual no mês anterior a [from] e cria o
/// novo a partir de [from], sem reescrever meses passados. Se o atual começou
/// em [from] ou depois, ele nunca valeu: é removido em vez de encerrado.
({Budget? closed, String? removedId, Budget created}) replaceBudget(
  Budget current,
  Budget replacement,
  YearMonth from,
) {
  final (:closed, :removedId) = endBudget(current, from);
  return (closed: closed, removedId: removedId, created: replacement);
}

/// R3.4 / "Sem teto": [from] em diante a categoria fica sem teto. O atual é
/// encerrado no mês anterior; se começou em [from] ou depois, nunca valeu e é
/// removido.
({Budget? closed, String? removedId}) endBudget(
  Budget current,
  YearMonth from,
) {
  final neverActive = !current.validFrom.isBefore(from);
  return (
    closed: neverActive ? null : current.closedAt(from.previous),
    removedId: neverActive ? current.id : null,
  );
}

/// R10.7: tetos percentuais vigentes somando mais de 100% geram aviso.
bool percentBudgetsExceedIncome(Iterable<Budget> budgets, YearMonth month) {
  final total = budgets
      .where((b) => b.kind == BudgetKind.percentOfIncome && b.isActiveIn(month))
      .fold<int>(0, (sum, b) => sum + b.basisPoints!);
  return total > 10000;
}
