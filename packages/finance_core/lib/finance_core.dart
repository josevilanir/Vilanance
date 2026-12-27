/// Regras de negócio do Vilanance (spec `docs/proposta-app-financas.md`).
///
/// Dart puro: sem Flutter, sem banco, sem I/O. Dinheiro é `int` em centavos com
/// sinal (negativo = saída).
library;

export 'src/accounts/account_kind.dart';
export 'src/accounts/account_rules.dart';
export 'src/budgets/budget.dart';
export 'src/budgets/budget_evaluation.dart';
export 'src/budgets/limit_snap.dart';
export 'src/calendar/calendar_date.dart';
export 'src/calendar/year_month.dart';
export 'src/categories/default_category.dart';
export 'src/categories/system_category.dart';
export 'src/competence/competence.dart';
export 'src/coverage/coverage.dart';
export 'src/dedup/dedup.dart';
export 'src/installments/installment.dart';
export 'src/installments/installment_group.dart';
export 'src/merchants/apply_scope.dart';
export 'src/merchants/bank_descriptor.dart';
export 'src/merchants/investment_descriptor.dart';
export 'src/merchants/merchant_normalizer.dart';
export 'src/merchants/merchant_rule.dart';
export 'src/merchants/system_merchant_rules.dart';
export 'src/money/amount_digits.dart';
export 'src/money/brl_format.dart';
export 'src/reconciliation/pair_outcome.dart';
export 'src/reconciliation/reconcile.dart';
export 'src/reconciliation/reconciliation_models.dart';
export 'src/shares/shareable_description.dart';
export 'src/shares/shares.dart';
export 'src/suggestions/suggestion_rules.dart';
export 'src/summary/category_shares.dart';
export 'src/summary/investments.dart';
export 'src/summary/month_summary.dart';
export 'src/summary/spending_pace.dart';
export 'src/summary/tracked_overview.dart';
export 'src/text/text_folding.dart';
export 'src/transactions/manual_entry_rules.dart';
export 'src/transactions/transaction_enums.dart';
