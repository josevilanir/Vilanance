import 'package:meta/meta.dart';

import '../calendar/year_month.dart';
import '../transactions/transaction_enums.dart';

/// Um lançamento como os números do mês o enxergam.
@immutable
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.accountId,
    required this.competence,
    required this.purchaseDate,
    required this.amountCents,
    required this.type,
    required this.origin,
    required this.recordStatus,
    this.reconciliationStatus,
    this.categoryId,
    this.merchant,
    this.ownTransfer = false,
    this.othersCents = 0,
    this.isInvestment = false,
  });

  final String id;
  final String accountId;

  /// R1: mês de competência já calculado.
  final YearMonth competence;
  final DateTime purchaseDate;
  final int amountCents;
  final TransactionType type;
  final TransactionOrigin origin;
  final RecordStatus recordStatus;
  final ReconciliationStatus? reconciliationStatus;
  final String? categoryId;

  /// Descrição limpa, para "Maiores estabelecimentos" (T02).
  final String? merchant;

  /// R2.2: transferência entre contas próprias, marcada pelo usuário.
  final bool ownTransfer;

  /// R19.2: soma das partes de outras pessoas, com sinal.
  final int othersCents;

  final bool isInvestment;

  int get ownCents => amountCents - othersCents;
}

/// Lado do lançamento na conta do mês (§5.2).
enum LedgerSide { expense, income, investment, excluded }

const _expenseTypes = {
  TransactionType.purchase,
  TransactionType.refund,
  TransactionType.fee,
  TransactionType.iof,
  TransactionType.transferOut,
  TransactionType.adjustment,
};

const _incomeTypes = {TransactionType.income, TransactionType.transferIn};

/// §5.2: onde um lançamento entra.
///
/// Fora dos números: staging (R4.3), manual conciliado (R11.6), transferência
/// própria (R2.2) e pagamento de fatura. R2.1 (pagamento de cartão não
/// cadastrado) chega aqui já como compra em "Fatura não detalhada".
LedgerSide sideOf(LedgerEntry e) {
  if (e.recordStatus != RecordStatus.confirmed) return LedgerSide.excluded;
  if (e.reconciliationStatus == ReconciliationStatus.reconciled) {
    return LedgerSide.excluded;
  }
  if (e.ownTransfer || e.type == TransactionType.billPayment) {
    return LedgerSide.excluded;
  }
  if (e.isInvestment) return LedgerSide.investment;
  if (_expenseTypes.contains(e.type)) return LedgerSide.expense;
  if (_incomeTypes.contains(e.type)) return LedgerSide.income;
  return LedgerSide.excluded;
}

@immutable
class MonthSummary {
  const MonthSummary({
    required this.month,
    required this.spentCents,
    required this.incomeCents,
    required this.spentByCategory,
    required this.spentByAccount,
    required this.spentByMerchant,
    required this.incomeByCategory,
    this.othersSpentCents = 0,
    this.investedOutCents = 0,
    this.investedInCents = 0,
  });

  final YearMonth month;

  /// Gasto do mês, positivo. Estornos abatem.
  final int spentCents;
  final int incomeCents;

  /// Chave nula = sem categoria.
  final Map<String?, int> spentByCategory;
  final Map<String, int> spentByAccount;
  final Map<String, int> spentByMerchant;
  final Map<String?, int> incomeByCategory;

  /// R19.3: quanto dos gastos do mês é de outras pessoas.
  final int othersSpentCents;

  int get totalSpentCents => spentCents + othersSpentCents;

  final int investedOutCents;
  final int investedInCents;

  int get netInvestedCents => investedOutCents - investedInCents;

  bool get hasInvestment => investedOutCents > 0 || investedInCents > 0;

  bool get isEmpty => spentCents == 0 && incomeCents == 0 && !hasInvestment;

  int get freeCents => incomeCents - spentCents - netInvestedCents;

  int spentIn(String categoryId) => spentByCategory[categoryId] ?? 0;
}

/// R2: soma do mês. É a única função de soma do app: Início, tetos (R10.4) e
/// prévias usam ela, para que nada conte diferente em dois lugares.
MonthSummary summarizeMonth(YearMonth month, Iterable<LedgerEntry> entries) {
  var spent = 0;
  var income = 0;
  var othersSpent = 0;
  var investedOut = 0;
  var investedIn = 0;
  final byCategory = <String?, int>{};
  final byAccount = <String, int>{};
  final byMerchant = <String, int>{};
  final incomeByCategory = <String?, int>{};

  for (final e in entries.where((e) => e.competence == month)) {
    switch (sideOf(e)) {
      case LedgerSide.expense:
        othersSpent -= e.othersCents;
        final value = -e.ownCents;
        if (value == 0) break;
        spent += value;
        byCategory.update(
          e.categoryId,
          (v) => v + value,
          ifAbsent: () => value,
        );
        byAccount.update(e.accountId, (v) => v + value, ifAbsent: () => value);
        if (e.merchant != null) {
          byMerchant.update(
            e.merchant!,
            (v) => v + value,
            ifAbsent: () => value,
          );
        }
      case LedgerSide.income:
        final value = e.ownCents;
        if (value == 0) break;
        income += value;
        incomeByCategory.update(
          e.categoryId,
          (v) => v + value,
          ifAbsent: () => value,
        );
      case LedgerSide.investment:
        final value = e.ownCents;
        if (value < 0) {
          investedOut -= value;
        } else {
          investedIn += value;
        }
      case LedgerSide.excluded:
        break;
    }
  }
  return MonthSummary(
    month: month,
    spentCents: spent,
    incomeCents: income,
    spentByCategory: byCategory,
    spentByAccount: byAccount,
    spentByMerchant: byMerchant,
    incomeByCategory: incomeByCategory,
    othersSpentCents: othersSpent,
    investedOutCents: investedOut,
    investedInCents: investedIn,
  );
}
