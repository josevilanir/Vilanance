import '../transactions/transaction_enums.dart';
import 'account_kind.dart';

/// §4 Account: cartão tem dia de fechamento e de vencimento (1 a 31); as
/// demais contas não têm nenhum.
bool hasValidBillingDays(AccountKind kind, int? closingDay, int? dueDay) {
  if (kind != AccountKind.creditCard) {
    return closingDay == null && dueDay == null;
  }
  bool valid(int? day) => day != null && day >= 1 && day <= 31;
  return valid(closingDay) && valid(dueDay);
}

/// Total lido de uma fatura (Etapa 2, T08): a soma do arquivo sem os
/// pagamentos da própria fatura. Positivo = a pagar.
int statementReadTotalCents(
  Iterable<({TransactionType type, int amountCents})> lines,
) => lines
    .where((l) => l.type != TransactionType.billPayment)
    .fold(0, (total, l) => total - l.amountCents);
