import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';

import '../../database/app_database.dart';
import '../data/transactions_repository.dart';
import 'amount_query.dart';

/// T03: o tipo como a pessoa pensa.
enum KindFilter { expense, income, transfer }

enum KindSegment { all, expense, income, review }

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
  TransactionFilter({
    this.query = '',
    Set<String> accountIds = const {},
    Set<String?> categoryIds = const {},
    this.segment = KindSegment.all,
    this.transfersOnly = false,
    this.origin,
    this.reconciliation,
  }) : accountIds = Set.unmodifiable(accountIds),
       categoryIds = Set.unmodifiable(categoryIds);

  final String query;
  final Set<String> accountIds;
  final Set<String?> categoryIds;
  final KindSegment segment;
  final bool transfersOnly;
  final TransactionOrigin? origin;
  final ReconciliationFilter? reconciliation;

  TransactionFilter copyWith({
    String? query,
    Set<String>? accountIds,
    Set<String?>? categoryIds,
    KindSegment? segment,
    bool? transfersOnly,
    TransactionOrigin? Function()? origin,
    ReconciliationFilter? Function()? reconciliation,
  }) => TransactionFilter(
    query: query ?? this.query,
    accountIds: accountIds ?? this.accountIds,
    categoryIds: categoryIds ?? this.categoryIds,
    segment: segment ?? this.segment,
    transfersOnly: transfersOnly ?? this.transfersOnly,
    origin: origin != null ? origin() : this.origin,
    reconciliation: reconciliation != null
        ? reconciliation()
        : this.reconciliation,
  );

  @override
  bool operator ==(Object other) =>
      other is TransactionFilter &&
      other.query == query &&
      setEquals(other.accountIds, accountIds) &&
      setEquals(other.categoryIds, categoryIds) &&
      other.segment == segment &&
      other.transfersOnly == transfersOnly &&
      other.origin == origin &&
      other.reconciliation == reconciliation;

  @override
  int get hashCode => Object.hash(
    query,
    Object.hashAllUnordered(accountIds),
    Object.hashAllUnordered(categoryIds),
    segment,
    transfersOnly,
    origin,
    reconciliation,
  );
}

@immutable
class TransactionList {
  const TransactionList({
    required this.month,
    required this.groups,
    required this.count,
    required this.spentCents,
    required this.incomeCents,
    required this.reviewCount,
    required this.isMonthEmpty,
    required this.pairedImportedIds,
    required this.trackedIds,
  });

  final YearMonth month;
  final List<DayGroup> groups;
  final int count;
  final int spentCents;
  final int incomeCents;
  final int reviewCount;
  final bool isMonthEmpty;
  final Set<String> pairedImportedIds;
  final Set<String> trackedIds;

  ReconciliationFilter? stateOf(TransactionRow r) =>
      reconciliationOf(r, pairedImportedIds, trackedIds);
}

TransactionList listTransactions(
  YearMonth month,
  List<TransactionRow> rows,
  TransactionFilter filter, {
  required Set<String> pairedImportedIds,
  required Set<String> trackedIds,
}) {
  final groups = filterAndGroup(
    rows,
    filter,
    pairedImportedIds: pairedImportedIds,
    trackedIds: trackedIds,
  );
  final shown = [for (final g in groups) ...g.items];
  final totals = summarizeMonth(month, shown.map(toLedgerEntry));
  return TransactionList(
    month: month,
    groups: groups,
    count: shown.length,
    spentCents: totals.spentCents,
    incomeCents: totals.incomeCents,
    reviewCount: rows
        .where(
          (r) =>
              _needsReview(reconciliationOf(r, pairedImportedIds, trackedIds)),
        )
        .length,
    isMonthEmpty: rows.every(_isAbsorbed),
    pairedImportedIds: pairedImportedIds,
    trackedIds: trackedIds,
  );
}

bool _isAbsorbed(TransactionRow r) =>
    r.origin == TransactionOrigin.manual &&
    r.reconciliationStatus == ReconciliationStatus.reconciled;

bool _needsReview(ReconciliationFilter? state) => switch (state) {
  ReconciliationFilter.awaiting ||
  ReconciliationFilter.notFound ||
  ReconciliationFilter.notLaunched => true,
  ReconciliationFilter.reconciled || null => false,
};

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
  required Set<String> trackedIds,
}) {
  final query = foldForMatching(filter.query.trim());
  final matchesAmount = amountMatcher(query);
  bool matches(TransactionRow r) {
    if (filter.accountIds.isNotEmpty &&
        !filter.accountIds.contains(r.accountId)) {
      return false;
    }
    if (filter.categoryIds.isNotEmpty &&
        !filter.categoryIds.contains(r.categoryId)) {
      return false;
    }
    if (filter.origin != null && r.origin != filter.origin) return false;
    if (filter.transfersOnly && kindOf(r) != KindFilter.transfer) return false;
    final state = reconciliationOf(r, pairedImportedIds, trackedIds);
    final inSegment = switch (filter.segment) {
      KindSegment.all => true,
      KindSegment.expense => sideOf(toLedgerEntry(r)) == LedgerSide.expense,
      KindSegment.income => sideOf(toLedgerEntry(r)) == LedgerSide.income,
      KindSegment.review => _needsReview(state),
    };
    if (!inSegment) return false;
    if (filter.reconciliation != null) {
      if (state != filter.reconciliation) return false;
    } else if (_isAbsorbed(r)) {
      return false;
    }
    if (query.isEmpty) return true;
    return matchesAmount(r.amountCents) ||
        foldForMatching(r.cleanDescription).contains(query) ||
        foldForMatching(r.originalDescription ?? '').contains(query);
  }

  final groups = <DayGroup>[];
  for (final r in rows.where(matches)) {
    final ledger = toLedgerEntry(r);
    final counted = switch (sideOf(ledger)) {
      LedgerSide.excluded || LedgerSide.investment => 0,
      _ => ledger.ownCents,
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

ReconciliationFilter? reconciliationOf(
  TransactionRow r,
  Set<String> pairedImportedIds,
  Set<String> trackedIds,
) {
  if (r.origin == TransactionOrigin.imported) {
    if (pairedImportedIds.contains(r.id)) {
      return ReconciliationFilter.reconciled;
    }
    final isNotLaunched =
        sideOf(toLedgerEntry(r)) == LedgerSide.expense &&
        isTrackedSpending(
          r.type,
          r.categoryId,
          trackedIds,
          ownTransfer: r.ownTransfer,
        );
    return isNotLaunched ? ReconciliationFilter.notLaunched : null;
  }
  return switch (r.reconciliationStatus) {
    ReconciliationStatus.awaiting => ReconciliationFilter.awaiting,
    ReconciliationStatus.notFound => ReconciliationFilter.notFound,
    ReconciliationStatus.reconciled => ReconciliationFilter.reconciled,
    ReconciliationStatus.none || null => null,
  };
}
