import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_provider.dart';
import '../../database/database_provider.dart';
import 'widget_summary.dart';

final widgetSummaryChangesProvider = Provider<Stream<void>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.transactions,
      db.categories,
      db.budgets,
      db.appSettings,
    ]),
  );
});

final readWidgetSummaryProvider = Provider<Future<WidgetSummary?> Function()>((
  ref,
) {
  final transactions = ref.watch(transactionsRepositoryProvider);
  final categories = ref.watch(categoriesRepositoryProvider);
  final budgets = ref.watch(budgetsRepositoryProvider);
  final settings = ref.watch(settingsRepositoryProvider);
  final clock = ref.watch(clockProvider);
  return () async {
    final month = YearMonth.of(clock());
    final entries = await transactions.ledgerFor(month);
    final trackedIds = trackedExpenseIds(await categories.all());
    final limits = await budgets.all();
    final current = await settings.get();
    if (!current.onboardingDone) return null;
    return WidgetSummary.from(
      trackedOverview(
        month,
        entries: entries,
        trackedCategoryIds: trackedIds,
        budgets: limits,
        referenceIncomeCents: current.referenceIncomeCents,
      ),
      month: month,
      discreet: current.discreetMode,
    );
  };
});
