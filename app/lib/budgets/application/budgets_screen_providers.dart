import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../home/application/home_providers.dart';
import '../../settings/application/settings_providers.dart';
import 'budgets_provider.dart';

/// Uma categoria no T12: o que gastou no mês, o teto vigente e a média dos
/// últimos 3 meses (para o editor).
@immutable
class BudgetLine {
  const BudgetLine({
    required this.category,
    required this.spentCents,
    required this.averageCents,
    this.evaluation,
  });

  final CategoryRow category;
  final int spentCents;

  /// Nula sem nenhum mês anterior com dados.
  final int? averageCents;

  /// Nula = acompanhada sem teto, ou não acompanhada.
  final BudgetEvaluation? evaluation;

  Budget? get budget => evaluation?.budget;
}

/// T12 Tetos e acompanhamento, no mês corrente.
@immutable
class BudgetsScreenData {
  const BudgetsScreenData({
    required this.month,
    required this.base,
    required this.limitSumCents,
    required this.percentOverIncome,
    required this.tracked,
    required this.untracked,
  });

  final YearMonth month;

  /// R10.3: a base dos tetos em %.
  final ({int? cents, IncomeBasis basis}) base;

  /// Soma dos tetos com valor no mês.
  final int limitSumCents;

  /// R10.7: tetos percentuais somam mais de 100%.
  final bool percentOverIncome;
  final List<BudgetLine> tracked;
  final List<BudgetLine> untracked;

  /// R10.7 no editor: os tetos em % das outras categorias mais [basisPoints]
  /// passam de 100% (aviso; salvar continua permitido).
  bool percentOverIncomeWith(String categoryId, int basisPoints) {
    final others = tracked
        .where((l) => l.category.id != categoryId)
        .map((l) => l.budget)
        .whereType<Budget>()
        .where((b) => b.kind == BudgetKind.percentOfIncome)
        .fold<int>(0, (sum, b) => sum + b.basisPoints!);
    return others + basisPoints > 10000;
  }
}

/// Meses anteriores usados na média do editor.
const _averageMonths = 3;

final budgetsScreenProvider = FutureProvider.autoDispose<BudgetsScreenData>((
  ref,
) async {
  final month = YearMonth.of(ref.read(clockProvider)());
  final entries = await ref.watch(monthLedgerProvider(month).future);
  final history = [
    for (var back = 1; back <= _averageMonths; back++) month.addMonths(-back),
  ];
  final past = <({MonthSummary summary, bool hasShared})>[
    for (final m in history) await _pastMonth(ref, m),
  ];
  final categories = await ref.watch(categoriesProvider.future);
  final budgets = await ref.watch(budgetsProvider.future);
  final settings = await ref.watch(settingsProvider.future);

  final summary = summarizeMonth(month, entries);
  final trackable = categories.where((c) => isTrackable(c.systemKey, c.nature));
  final byId = {for (final c in trackable) c.id: c};
  final overview = trackedOverview(
    month,
    entries: entries,
    trackedCategoryIds: [
      for (final c in trackable)
        if (c.tracked) c.id,
    ],
    budgets: budgets,
    referenceIncomeCents: settings.referenceIncomeCents,
  );
  int? average(String id) => averageSpentCents([
    for (final s in past)
      s.summary.spentCents == 0 && s.summary.incomeCents == 0 && !s.hasShared
          ? null
          : s.summary.spentIn(id),
  ]);

  return BudgetsScreenData(
    month: month,
    base: incomeBase(summary.incomeCents, settings.referenceIncomeCents),
    limitSumCents: overview.limitCents,
    percentOverIncome: percentBudgetsExceedIncome(budgets, month),
    tracked: [
      for (final line in overview.lines)
        BudgetLine(
          category: byId[line.categoryId]!,
          spentCents: line.spentCents,
          averageCents: average(line.categoryId),
          evaluation: line.evaluation,
        ),
    ],
    untracked: [
      for (final c in trackable)
        if (!c.tracked)
          BudgetLine(
            category: c,
            spentCents: summary.spentIn(c.id),
            averageCents: average(c.id),
          ),
    ],
  );
});

Future<({MonthSummary summary, bool hasShared})> _pastMonth(
  Ref ref,
  YearMonth month,
) async {
  final entries = await ref.watch(monthLedgerProvider(month).future);
  return (
    summary: summarizeMonth(month, entries),
    hasShared: hasSharedEntries(month, entries),
  );
}
