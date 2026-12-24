import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../months/application/selected_month_provider.dart';
import 'transaction_filter.dart';

class TransactionFilterController extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => const TransactionFilter();

  void setQuery(String query) => state = state.copyWith(query: query);

  void setAccount(String? id) => state = state.copyWith(accountId: () => id);

  void setCategory(String? id) => state = state.copyWith(categoryId: () => id);

  void setKind(KindFilter? kind) => state = state.copyWith(kind: () => kind);

  void setOrigin(TransactionOrigin? origin) =>
      state = state.copyWith(origin: () => origin);

  void setReconciliation(ReconciliationFilter? value) =>
      state = state.copyWith(reconciliation: () => value);

  /// Vindo do Início: o mês que estava aberto e, se foi tocada, só a categoria.
  void showFromHome(YearMonth month, {String? categoryId}) {
    ref.read(selectedMonthProvider.notifier).show(month);
    state = TransactionFilter(categoryId: categoryId);
  }
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterController, TransactionFilter>(
      TransactionFilterController.new,
    );

/// Seleção múltipla da T03 (ids). Vazia = fora do modo de seleção.
class SelectionController extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref
      ..watch(selectedMonthProvider)
      ..watch(transactionFilterProvider);
    return const {};
  }

  void toggle(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};

  void clear() => state = const {};
}

final selectionProvider = NotifierProvider<SelectionController, Set<String>>(
  SelectionController.new,
);

final monthRowsProvider = StreamProvider.autoDispose
    .family<List<TransactionRow>, YearMonth>(
      (ref, month) =>
          ref.watch(transactionsRepositoryProvider).watchConfirmedIn(month),
    );

final pairedImportedIdsProvider = StreamProvider.autoDispose<Set<String>>(
  (ref) => ref.watch(transactionsRepositoryProvider).watchPairedImportedIds(),
);

/// A lista da T03 já filtrada e agrupada por dia.
final transactionGroupsProvider =
    FutureProvider.autoDispose<
      ({YearMonth month, List<DayGroup> groups, Set<String> paired})
    >((ref) async {
      final month = ref.watch(selectedMonthProvider);
      final filter = ref.watch(transactionFilterProvider);
      final rows = await ref.watch(monthRowsProvider(month).future);
      final paired = await ref.watch(pairedImportedIdsProvider.future);
      return (
        month: month,
        groups: filterAndGroup(rows, filter, pairedImportedIds: paired),
        paired: paired,
      );
    });
