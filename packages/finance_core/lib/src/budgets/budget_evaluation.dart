import 'package:meta/meta.dart';

import 'budget.dart';

/// R10.5: faixas. Os nomes de token do design são `positive`, `warning`,
/// `danger`.
enum BudgetBand {
  /// Até 79%.
  within,

  /// 80% a 100%.
  attention,

  /// Acima de 100%.
  exceeded,

  /// Teto percentual sem base: "Aguardando entradas".
  awaitingBase,
}

/// R10.3: de onde veio a base de um teto percentual.
enum IncomeBasis { monthIncome, referenceIncome, none }

@immutable
class BudgetEvaluation {
  const BudgetEvaluation({
    required this.budget,
    required this.spentCents,
    required this.limitCents,
    required this.basis,
    required this.band,
  });

  final Budget budget;
  final int spentCents;

  /// Nulo quando o teto percentual não tem base.
  final int? limitCents;
  final IncomeBasis basis;
  final BudgetBand band;

  /// Percentual consumido, arredondado para baixo. Nulo sem limite.
  int? get percentUsed {
    final limit = limitCents;
    if (limit == null) return null;
    if (limit == 0) return spentCents > 0 ? 100 : 0;
    return spentCents * 100 ~/ limit;
  }
}

/// R10.2–R10.5: limite e faixa de um teto.
///
/// [spentCents] vem de `summarizeMonth` (R10.4: manuais abertos e importados,
/// sem duplicar conciliados). Base do percentual: entradas confirmadas do mês;
/// sem elas, a renda de referência; sem nenhuma, "Aguardando".
BudgetEvaluation evaluateBudget(
  Budget budget, {
  required int spentCents,
  required int monthIncomeCents,
  int? referenceIncomeCents,
}) {
  final (limit, basis) = _limit(budget, monthIncomeCents, referenceIncomeCents);
  return BudgetEvaluation(
    budget: budget,
    spentCents: spentCents,
    limitCents: limit,
    basis: basis,
    band: limit == null ? BudgetBand.awaitingBase : bandFor(spentCents, limit),
  );
}

(int?, IncomeBasis) _limit(Budget budget, int income, int? reference) {
  if (budget.kind == BudgetKind.fixedAmount) {
    return (budget.amountCents, IncomeBasis.none);
  }
  final (:cents, :basis) = incomeBase(income, reference);
  if (cents == null) return (null, IncomeBasis.none);
  return (percentOfCents(cents, budget.basisPoints!), basis);
}

/// R10.3: base dos tetos percentuais. Entradas confirmadas do mês; sem elas,
/// a renda de referência; sem nenhuma, nula ("Aguardando entradas").
({int? cents, IncomeBasis basis}) incomeBase(
  int monthIncomeCents,
  int? referenceIncomeCents,
) {
  if (monthIncomeCents > 0) {
    return (cents: monthIncomeCents, basis: IncomeBasis.monthIncome);
  }
  if (referenceIncomeCents != null && referenceIncomeCents > 0) {
    return (cents: referenceIncomeCents, basis: IncomeBasis.referenceIncome);
  }
  return (cents: null, basis: IncomeBasis.none);
}

/// [basisPoints] (12,5% = 1250) de [baseCents], arredondado ao centavo mais
/// próximo sem passar por double. T12: conversão em tempo real no editor.
int percentOfCents(int baseCents, int basisPoints) =>
    (baseCents * basisPoints + 5000) ~/ 10000;

/// T12: quanto [amountCents] é de [baseCents], em centésimos de ponto,
/// arredondado ao mais próximo. Nulo sem base.
int? basisPointsOf(int amountCents, int baseCents) =>
    baseCents <= 0 ? null : (amountCents * 10000 + baseCents ~/ 2) ~/ baseCents;

bool canBePercentOf(int amountCents, int baseCents) =>
    amountCents * 10000 >= baseCents;

/// T12: média do gasto da categoria nos últimos meses. Nulo = mês sem nenhum
/// lançamento (o app ainda não era usado): não puxa a média para baixo.
int? averageSpentCents(Iterable<int?> monthlySpentCents) {
  final months = monthlySpentCents.whereType<int>().toList();
  if (months.isEmpty) return null;
  final total = months.fold<int>(0, (sum, cents) => sum + cents);
  return (total + months.length ~/ 2) ~/ months.length;
}

/// R10.5 em inteiros: < 80% dentro, 80–100% atenção, > 100% estourado.
BudgetBand bandFor(int spentCents, int limitCents) {
  if (limitCents <= 0) {
    return spentCents > 0 ? BudgetBand.exceeded : BudgetBand.within;
  }
  if (spentCents * 100 < limitCents * 80) return BudgetBand.within;
  if (spentCents <= limitCents) return BudgetBand.attention;
  return BudgetBand.exceeded;
}

/// R10.8 / R10.9: como o teto fica antes e depois de uma mudança.
@immutable
class BudgetPreview {
  const BudgetPreview(this.before, this.after);

  final BudgetEvaluation before;
  final BudgetEvaluation after;

  bool get changesBand => before.band != after.band;
}

/// [spentDeltaCents] positivo = mais gasto (um novo lançamento de R$ 37,00
/// é +3700). Na Etapa 5 o delta já vem sem os manuais unidos (R10.8).
BudgetPreview previewBudget(
  Budget budget, {
  required int spentCents,
  required int spentDeltaCents,
  required int monthIncomeCents,
  int? referenceIncomeCents,
  int monthIncomeDeltaCents = 0,
}) => BudgetPreview(
  evaluateBudget(
    budget,
    spentCents: spentCents,
    monthIncomeCents: monthIncomeCents,
    referenceIncomeCents: referenceIncomeCents,
  ),
  evaluateBudget(
    budget,
    spentCents: spentCents + spentDeltaCents,
    monthIncomeCents: monthIncomeCents + monthIncomeDeltaCents,
    referenceIncomeCents: referenceIncomeCents,
  ),
);
