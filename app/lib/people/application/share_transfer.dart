import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';
import '../../transactions/data/transactions_repository.dart';

/// R19.3: transferência própria e pagamento de fatura não guardam partes.
bool canHoldShares(TransactionRow row) =>
    !row.ownTransfer &&
    row.type != TransactionType.billPayment &&
    !isInvestmentCategory(row.categoryId);

/// R19.6: as partes que o importado herda dos manuais que absorveu.
List<PersonShare> carriedShares(
  Iterable<TransactionRow> manuals,
  Map<String, List<PersonShare>> sharesById, {
  required int importedCents,
}) {
  final merged = mergeShares([
    for (final m in manuals) sharesById[m.id] ?? const <PersonShare>[],
  ]);
  if (merged.isEmpty) return const [];
  final from = manuals.fold(0, (sum, m) => sum + m.amountCents);
  return rescaleShares(merged, fromCents: from, toCents: importedCents);
}

/// R19.5: a parcela mais próxima antes de `number` que ainda conta e não foi
/// marcada "só esta".
TransactionRow? previousInstallment(
  Iterable<TransactionRow> siblings,
  int number,
) {
  TransactionRow? best;
  for (final s in siblings) {
    final n = s.installmentNumber;
    if (n == null || n >= number) continue;
    if (s.sharesOneOff) continue;
    if (sideOf(toLedgerEntry(s)) == LedgerSide.excluded) continue;
    if (best == null || n > best.installmentNumber!) best = s;
  }
  return best;
}
