import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';

import '../../database/app_database.dart';
import '../data/transactions_repository.dart';

/// T03: o tipo como a pessoa pensa.
enum KindFilter { expense, income, transfer }

/// T03: estado de conciliação (R11).
enum ReconciliationFilter {
  /// Manual esperando a fatura.
  awaiting,

  /// Manual que o lote não trouxe (R11.8).
  notFound,

  /// Importado sem manual correspondente.
  notLaunched,

  /// Par unido: o importado e o manual absorvido.
  reconciled,
}

@immutable
class TransactionFilter {
  const TransactionFilter({
    required this.month,
    this.query = '',
    this.accountId,
    this.categoryId,
    this.kind,
    this.origin,
    this.reconciliation,
  });

  final YearMonth month;
  final String query;
  final String? accountId;
  final String? categoryId;
  final KindFilter? kind;
  final TransactionOrigin? origin;
  final ReconciliationFilter? reconciliation;

  /// Chips que restringem a lista (o mês sempre restringe).
  bool get hasRefinements =>
      accountId != null ||
      categoryId != null ||
      kind != null ||
      origin != null ||
      reconciliation != null;

  TransactionFilter copyWith({
    YearMonth? month,
    String? query,
    String? Function()? accountId,
    String? Function()? categoryId,
    KindFilter? Function()? kind,
    TransactionOrigin? Function()? origin,
    ReconciliationFilter? Function()? reconciliation,
  }) => TransactionFilter(
    month: month ?? this.month,
    query: query ?? this.query,
    accountId: accountId != null ? accountId() : this.accountId,
    categoryId: categoryId != null ? categoryId() : this.categoryId,
    kind: kind != null ? kind() : this.kind,
    origin: origin != null ? origin() : this.origin,
    reconciliation: reconciliation != null
        ? reconciliation()
        : this.reconciliation,
  );
}

/// Um dia da lista, com o total que conta (§5.2).
@immutable
class DayGroup {
  const DayGroup(this.day, this.totalCents, this.items);

  final DateTime day;

  /// Entradas menos saídas do dia; conciliados e transferências próprias não
  /// entram (`sideOf`).
  final int totalCents;
  final List<TransactionRow> items;
}

/// Filtra e agrupa por dia (já vem ordenado do mais recente).
///
/// Um manual conciliado fica fora da lista padrão: o importado que o absorveu
/// o representa, com o ícone de link (R11.6). Ele só aparece pedindo
/// "Conciliado".
List<DayGroup> filterAndGroup(
  List<TransactionRow> rows,
  TransactionFilter filter, {
  required Set<String> pairedImportedIds,
}) {
  final query = foldForMatching(filter.query.trim());
  bool matches(TransactionRow r) {
    if (filter.accountId != null && r.accountId != filter.accountId) {
      return false;
    }
    if (filter.categoryId != null && r.categoryId != filter.categoryId) {
      return false;
    }
    if (filter.origin != null && r.origin != filter.origin) return false;
    if (filter.kind != null && kindOf(r) != filter.kind) return false;
    final state = reconciliationOf(r, pairedImportedIds);
    if (filter.reconciliation != null) {
      if (state != filter.reconciliation) return false;
    } else if (r.origin == TransactionOrigin.manual &&
        state == ReconciliationFilter.reconciled) {
      return false;
    }
    if (query.isEmpty) return true;
    return foldForMatching(r.cleanDescription).contains(query) ||
        foldForMatching(r.originalDescription ?? '').contains(query);
  }

  final groups = <DayGroup>[];
  for (final r in rows.where(matches)) {
    final ledger = toLedgerEntry(r);
    final counted = switch (sideOf(ledger)) {
      LedgerSide.excluded => 0,
      _ => r.amountCents,
    };
    if (groups.isNotEmpty && groups.last.day.isSameDay(r.purchaseDate)) {
      final last = groups.removeLast();
      groups.add(
        DayGroup(last.day, last.totalCents + counted, [...last.items, r]),
      );
    } else {
      groups.add(DayGroup(r.purchaseDate.dateOnly, counted, [r]));
    }
  }
  return groups;
}

KindFilter kindOf(TransactionRow r) {
  if (r.ownTransfer ||
      r.type == TransactionType.billPayment ||
      r.type == TransactionType.transferIn ||
      r.type == TransactionType.transferOut) {
    return KindFilter.transfer;
  }
  return r.amountCents > 0 ? KindFilter.income : KindFilter.expense;
}

/// Estado de conciliação de uma linha; nulo quando não se aplica (manual da
/// Carteira, importado que não é gasto nem entrada).
ReconciliationFilter? reconciliationOf(
  TransactionRow r,
  Set<String> pairedImportedIds,
) {
  if (r.origin == TransactionOrigin.imported) {
    return pairedImportedIds.contains(r.id)
        ? ReconciliationFilter.reconciled
        : ReconciliationFilter.notLaunched;
  }
  return switch (r.reconciliationStatus) {
    ReconciliationStatus.awaiting => ReconciliationFilter.awaiting,
    ReconciliationStatus.notFound => ReconciliationFilter.notFound,
    ReconciliationStatus.reconciled => ReconciliationFilter.reconciled,
    ReconciliationStatus.none || null => null,
  };
}
