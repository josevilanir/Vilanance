import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../budgets/application/budgets_provider.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../months/application/month_status_service.dart';
import '../../months/application/selected_month_provider.dart';
import '../../settings/application/settings_providers.dart';

/// Lançamentos com competência no mês, como o domínio enxerga (R1). Quem
/// decide o que conta é `summarizeMonth`.
final monthLedgerProvider = StreamProvider.autoDispose
    .family<List<LedgerEntry>, YearMonth>(
      (ref, month) =>
          ref.watch(transactionsRepositoryProvider).watchLedgerFor(month),
    );

/// R19.2: o mês tem lançamento que conta e foi dividido com outra pessoa,
/// mesmo que a parte do dono seja zero.
bool hasSharedEntries(YearMonth month, List<LedgerEntry> entries) =>
    entries.any(
      (e) =>
          e.competence == month &&
          e.othersCents != 0 &&
          sideOf(e) != LedgerSide.excluded,
    );

typedef Pace = ({
  List<int> curve,
  List<int> previousCurve,
  int? projectedCents,
  int? todayDay,
});

/// Tudo que o Início mostra de um mês.
@immutable
class HomeData {
  const HomeData({
    required this.month,
    required this.summary,
    required this.tracked,
    required this.completeness,
    required this.changePercent,
    required this.categories,
    required this.accounts,
    required this.pace,
    this.hasShared = false,
  });

  final YearMonth month;
  final MonthSummary summary;
  final TrackedOverview tracked;
  final MonthCompleteness completeness;

  /// "+12% vs setembro"; nulo se algum dos dois meses não está completo.
  final int? changePercent;
  final Map<String, CategoryRow> categories;
  final Map<String, AccountRow> accounts;
  final Pace pace;

  /// R19.2: o mês tem ao menos um lançamento dividido que conta.
  final bool hasShared;

  /// Nenhum lançamento que conte no mês.
  bool get isEmpty =>
      summary.spentCents == 0 && summary.incomeCents == 0 && !hasShared;

  /// Acompanhadas que existem e não estão arquivadas.
  bool get hasTracked => tracked.lines.isNotEmpty;
}

final homeDataProvider = FutureProvider.autoDispose<HomeData>((ref) async {
  final month = ref.watch(selectedMonthProvider);
  final entries = await ref.watch(monthLedgerProvider(month).future);
  final previousEntries = await ref.watch(
    monthLedgerProvider(month.previous).future,
  );
  // Arquivadas entram para mostrar o nome do que já foi lançado nelas.
  final categories = await ref.watch(allCategoriesProvider.future);
  final accounts = await ref.watch(allAccountsProvider.future);
  final budgets = await ref.watch(budgetsProvider.future);
  final settings = await ref.watch(settingsProvider.future);
  final completeness = await ref.watch(monthCompletenessProvider(month).future);
  final previousCompleteness = await ref.watch(
    monthCompletenessProvider(month.previous).future,
  );

  final summary = summarizeMonth(month, entries);
  final today = ref.read(clockProvider)();
  return HomeData(
    month: month,
    summary: summary,
    tracked: trackedOverview(
      month,
      entries: entries,
      trackedCategoryIds: trackedExpenseIds(categories),
      budgets: budgets,
      referenceIncomeCents: settings.referenceIncomeCents,
    ),
    completeness: completeness,
    hasShared: hasSharedEntries(month, entries),
    changePercent: spendingChangePercent(
      summary,
      summarizeMonth(month.previous, previousEntries),
      bothComplete:
          completeness.status == MonthStatus.complete &&
          previousCompleteness.status == MonthStatus.complete,
    ),
    categories: {for (final c in categories) c.id: c},
    accounts: {for (final a in accounts) a.id: a},
    pace: (
      curve: dailyCumulativeSpend(month, entries, today: today),
      previousCurve: dailyCumulativeSpend(
        month.previous,
        previousEntries,
        today: today,
      ),
      projectedCents: projectMonthEnd(month, entries, today: today),
      todayDay: month == YearMonth.of(today) ? today.day : null,
    ),
  );
});
