import 'package:finance_core/finance_core.dart';

import '../../l10n/dates.dart';

/// "R$ 450,00 por mês" ou "10% das entradas".
String budgetDescription(Budget budget, {required bool discreet}) =>
    switch (budget.kind) {
      BudgetKind.fixedAmount =>
        '${formatBrl(budget.amountCents!, discreet: discreet)} por mês',
      BudgetKind.percentOfIncome =>
        '${formatBasisPoints(budget.basisPoints!)} das entradas',
    };

/// R10.3: de onde vem a base dos tetos em %.
String incomeBaseText(
  ({int? cents, IncomeBasis basis}) base,
  YearMonth month, {
  required bool discreet,
}) {
  final cents = base.cents;
  return switch (base.basis) {
    IncomeBasis.monthIncome =>
      'Entradas de ${monthName(month)}: ${formatBrl(cents!, discreet: discreet)}',
    IncomeBasis.referenceIncome =>
      'Renda de referência: ${formatBrl(cents!, discreet: discreet)}',
    IncomeBasis.none => 'Aguardando entradas',
  };
}

/// T12: a conversão em tempo real do editor. [value] em centésimos de ponto
/// (percentual) ou centavos (valor fixo); [baseCents] da R10.3.
String? budgetConversionText(
  BudgetKind kind,
  int value,
  int? baseCents, {
  required bool discreet,
}) => switch ((kind, baseCents)) {
  (BudgetKind.percentOfIncome, null) =>
    'O valor sai quando as entradas chegarem.',
  (BudgetKind.percentOfIncome, final base?) =>
    '= ${formatBrl(percentOfCents(base, value), discreet: discreet)} por mês',
  (BudgetKind.fixedAmount, _) when discreet => null,
  (BudgetKind.fixedAmount, null) => null,
  (BudgetKind.fixedAmount, final base?) =>
    '= ${formatBasisPoints(basisPointsOf(value, base)!)} da base',
};
