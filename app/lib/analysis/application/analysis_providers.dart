import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../budgets/application/budgets_provider.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../home/application/home_providers.dart';
import '../../months/application/selected_month_provider.dart';
import '../../settings/application/settings_providers.dart';

typedef CategoryAmount = ({
  String? categoryId,
  int cents,
  int? limitCents,
  bool awaitingBase,
});

@immutable
class AnalysisData {
  const AnalysisData({
    required this.month,
    required this.entries,
    required this.summary,
    required this.tracked,
    required this.categories,
    required this.accounts,
    required this.baseCents,
    required this.percentOverIncome,
  });

  final YearMonth month;
  final List<LedgerEntry> entries;
  final MonthSummary summary;
  final TrackedOverview tracked;
  final Map<String, CategoryRow> categories;
  final Map<String, AccountRow> accounts;
  final int? baseCents;
  final bool percentOverIncome;

  int totalCents(LedgerSide side) =>
      side == LedgerSide.income ? summary.incomeCents : summary.spentCents;

  List<CategoryShare> shares(LedgerSide side) =>
      categoryShares(_byCategory(side));

  List<LedgerEntry> counted(LedgerSide side, [Set<String?>? categoryIds]) =>
      entries
          .where(
            (e) =>
                e.competence == month &&
                sideOf(e) == side &&
                e.ownCents != 0 &&
                (categoryIds == null || categoryIds.contains(e.categoryId)),
          )
          .toList()
        ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));

  int sumCents(LedgerSide side, Iterable<LedgerEntry> counted) {
    final signed = counted.fold(0, (sum, e) => sum + e.ownCents);
    return side == LedgerSide.expense ? -signed : signed;
  }

  bool isEmpty(LedgerSide side) =>
      counted(side).isEmpty && _budgets(side).isEmpty;

  List<String?> refundedIds(LedgerSide side) {
    final byCategory = _byCategory(side);
    if (!byCategory.values.any((cents) => cents < 0)) return const [];
    return [
      for (final e in byCategory.entries)
        if (e.value <= 0) e.key,
    ];
  }

  int refundedCents(LedgerSide side) => _byCategory(
    side,
  ).values.where((cents) => cents < 0).fold(0, (sum, cents) => sum + cents);

  List<CategoryAmount> amounts(LedgerSide side) {
    final byCategory = _byCategory(side);
    final budgets = _budgets(side);
    final trackedIds = {
      if (side == LedgerSide.expense)
        for (final line in tracked.lines) line.categoryId,
    };
    final ids = {
      for (final e in byCategory.entries)
        if (e.value > 0) e.key,
      ...budgets.keys,
    };
    return [
      for (final id in ids)
        (
          categoryId: id,
          cents: byCategory[id] ?? 0,
          limitCents: budgets[id]?.limitCents,
          awaitingBase: budgets[id]?.band == BudgetBand.awaitingBase,
        ),
    ]..sort((a, b) {
      final aTracked = trackedIds.contains(a.categoryId);
      if (aTracked != trackedIds.contains(b.categoryId)) {
        return aTracked ? -1 : 1;
      }
      return b.cents.compareTo(a.cents);
    });
  }

  Map<String?, BudgetEvaluation> _budgets(LedgerSide side) => {
    if (side == LedgerSide.expense)
      for (final line in tracked.lines) line.categoryId: ?line.evaluation,
  };

  Map<String?, int> _byCategory(LedgerSide side) => side == LedgerSide.income
      ? summary.incomeByCategory
      : summary.spentByCategory;
}

enum AnalysisChart { donut, bars }

enum SelectionKind { category, rest, refunds }

@immutable
class AnalysisSelection {
  const AnalysisSelection.category(this.categoryId)
    : kind = SelectionKind.category,
      groupIds = const [];

  const AnalysisSelection.rest(this.groupIds)
    : kind = SelectionKind.rest,
      categoryId = null;

  const AnalysisSelection.refunds(this.groupIds)
    : kind = SelectionKind.refunds,
      categoryId = null;

  factory AnalysisSelection.of(CategoryShare share) => switch (share) {
    SingleCategoryShare(:final categoryId) => AnalysisSelection.category(
      categoryId,
    ),
    RestShare(:final categoryIds) => AnalysisSelection.rest(categoryIds),
  };

  final SelectionKind kind;
  final String? categoryId;
  final List<String?> groupIds;

  Set<String?> get categoryIds =>
      kind == SelectionKind.category ? {categoryId} : groupIds.toSet();

  bool matches(CategoryShare share) => switch (share) {
    SingleCategoryShare(categoryId: final id) =>
      kind == SelectionKind.category && id == categoryId,
    RestShare() => kind == SelectionKind.rest,
  };

  AnalysisSelection? availableIn(
    AnalysisData data,
    LedgerSide side,
    AnalysisChart chart,
  ) {
    if (kind == SelectionKind.refunds) {
      final ids = data.refundedIds(side);
      return ids.isEmpty ? null : AnalysisSelection.refunds(ids);
    }
    if (chart == AnalysisChart.bars) {
      final shown =
          kind == SelectionKind.category &&
          data.amounts(side).any((a) => a.categoryId == categoryId);
      return shown ? this : null;
    }
    final shares = data.shares(side);
    final share =
        shares.where(matches).firstOrNull ?? shares.where(_grouped).firstOrNull;
    return share == null ? null : AnalysisSelection.of(share);
  }

  bool _grouped(CategoryShare share) =>
      kind == SelectionKind.category &&
      share is RestShare &&
      share.categoryIds.contains(categoryId);
}

final analysisProvider = FutureProvider.autoDispose<AnalysisData>((ref) async {
  final month = ref.watch(selectedMonthProvider);
  final entries = await ref.watch(monthLedgerProvider(month).future);
  final categories = await ref.watch(allCategoriesProvider.future);
  final accounts = await ref.watch(allAccountsProvider.future);
  final budgets = await ref.watch(budgetsProvider.future);
  final settings = await ref.watch(settingsProvider.future);
  final summary = summarizeMonth(month, entries);
  return AnalysisData(
    month: month,
    entries: entries,
    summary: summary,
    tracked: trackedOverview(
      month,
      entries: entries,
      trackedCategoryIds: trackedExpenseIds(categories),
      budgets: budgets,
      referenceIncomeCents: settings.referenceIncomeCents,
    ),
    categories: {for (final c in categories) c.id: c},
    accounts: {for (final a in accounts) a.id: a},
    baseCents: incomeBase(
      summary.incomeCents,
      settings.referenceIncomeCents,
    ).cents,
    percentOverIncome: percentBudgetsExceedIncome(budgets, month),
  );
});
