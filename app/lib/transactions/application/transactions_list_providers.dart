import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/database_provider.dart';
import '../../months/application/selected_month_provider.dart';
import 'category_options.dart';
import 'transaction_filter.dart';

class TransactionFilterController extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => TransactionFilter();

  void setQuery(String query) => state = state.copyWith(query: query);

  void setAccounts(Set<String> ids) => state = state.copyWith(accountIds: ids);

  void toggleAccount(String id) => setAccounts(_toggled(state.accountIds, id));

  void setCategories(Set<String?> ids) =>
      state = state.copyWith(categoryIds: ids);

  void toggleCategory(String? id) =>
      setCategories(_toggled(state.categoryIds, id));

  void setSegment(
    KindSegment segment, {
    List<CategoryRow> categories = const [],
  }) => state = state.copyWith(
    segment: segment,
    categoryIds: keepFitting(state.categoryIds, categories, segment),
    reconciliation: segment == KindSegment.review ? () => null : null,
  );

  void setTransfersOnly(bool value) =>
      state = state.copyWith(transfersOnly: value);

  void setOrigin(TransactionOrigin? origin) =>
      state = state.copyWith(origin: () => origin);

  void setReconciliation(ReconciliationFilter? value) => state = state.copyWith(
    reconciliation: () => value,
    segment: value != null && state.segment == KindSegment.review
        ? KindSegment.all
        : null,
  );

  void clearFilters() => state = TransactionFilter();

  void show(
    YearMonth month, {
    KindSegment segment = KindSegment.all,
    Set<String?> categoryIds = const {},
  }) {
    ref.read(selectedMonthProvider.notifier).show(month);
    state = TransactionFilter(segment: segment, categoryIds: categoryIds);
  }

  static Set<T> _toggled<T>(Set<T> set, T value) =>
      set.contains(value) ? ({...set}..remove(value)) : {...set, value};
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

  void keepOnly(Set<String> ids) {
    if (!ids.containsAll(state)) state = state.intersection(ids);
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
final transactionGroupsProvider = FutureProvider.autoDispose<TransactionList>((
  ref,
) async {
  final month = ref.watch(selectedMonthProvider);
  final filter = ref.watch(transactionFilterProvider);
  final rows = await ref.watch(monthRowsProvider(month).future);
  final paired = await ref.watch(pairedImportedIdsProvider.future);
  final categories = await ref.watch(allCategoriesProvider.future);
  return listTransactions(
    month,
    rows,
    filter,
    pairedImportedIds: paired,
    trackedIds: {
      for (final c in categories)
        if (c.tracked) c.id,
    },
  );
});
