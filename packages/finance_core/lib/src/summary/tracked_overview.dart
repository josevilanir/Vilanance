import 'package:meta/meta.dart';

import '../budgets/budget.dart';
import '../budgets/budget_evaluation.dart';
import '../calendar/year_month.dart';
import '../transactions/transaction_enums.dart';
import 'month_summary.dart';

/// Uma linha do bloco "Acompanhados" (T02).
@immutable
class TrackedLine {
  const TrackedLine({
    required this.categoryId,
    required this.spentCents,
    this.evaluation,
  });

  final String categoryId;
  final int spentCents;

  /// Nulo = categoria acompanhada sem teto (R3.3): mostra só o valor.
  final BudgetEvaluation? evaluation;
}

@immutable
class TrackedOverview {
  const TrackedOverview({
    required this.lines,
    required this.spentCents,
    required this.limitCents,
    required this.awaitingCount,
  });

  /// Da mais consumida para a menos; as sem teto no fim, por valor.
  final List<TrackedLine> lines;

  /// "R$ 812,40 de R$ 1.350,00": gasto e soma dos tetos com valor.
  final int spentCents;
  final int limitCents;

  /// "6 lançamentos aguardando fatura": manuais do mês ainda abertos que
  /// esperam a fatura.
  final int awaitingCount;
}

/// R10.4: o consumo usa a mesma soma do mês ([summarizeMonth]), que já tira
/// staging e manuais conciliados (R11).
TrackedOverview trackedOverview(
  YearMonth month, {
  required Iterable<LedgerEntry> entries,
  required Iterable<String> trackedCategoryIds,
  required Iterable<Budget> budgets,
  int? referenceIncomeCents,
}) {
  final summary = summarizeMonth(month, entries);
  final unsorted = [
    for (final id in trackedCategoryIds)
      TrackedLine(
        categoryId: id,
        spentCents: summary.spentIn(id),
        evaluation: switch (activeBudget(id, month, budgets)) {
          null => null,
          final budget => evaluateBudget(
            budget,
            spentCents: summary.spentIn(id),
            monthIncomeCents: summary.incomeCents,
            referenceIncomeCents: referenceIncomeCents,
          ),
        },
      ),
  ];
  // Empate mantém a ordem recebida: List.sort não é estável.
  final order = {for (var i = 0; i < unsorted.length; i++) unsorted[i]: i};
  final lines = [...unsorted]
    ..sort((a, b) {
      final c = _byConsumption(a, b);
      return c != 0 ? c : order[a]!.compareTo(order[b]!);
    });

  return TrackedOverview(
    lines: lines,
    spentCents: lines.fold(0, (sum, l) => sum + l.spentCents),
    limitCents: lines.fold(
      0,
      (sum, l) => sum + (l.evaluation?.limitCents ?? 0),
    ),
    awaitingCount: entries
        .where(
          (e) =>
              e.competence == month &&
              e.origin == TransactionOrigin.manual &&
              e.recordStatus == RecordStatus.confirmed &&
              e.reconciliationStatus == ReconciliationStatus.awaiting,
        )
        .length,
  );
}

/// Com teto antes, pelo percentual; sem teto depois, pelo valor.
int _byConsumption(TrackedLine a, TrackedLine b) {
  final pa = a.evaluation?.percentUsed;
  final pb = b.evaluation?.percentUsed;
  if (pa != null && pb != null) return pb.compareTo(pa);
  if (pa != null) return -1;
  if (pb != null) return 1;
  return b.spentCents.compareTo(a.spentCents);
}

/// T02: "+12% vs setembro". Só compara meses completos; sem gasto no mês
/// anterior não há base.
int? spendingChangePercent(
  MonthSummary current,
  MonthSummary previous, {
  required bool bothComplete,
}) {
  if (!bothComplete || previous.spentCents <= 0) return null;
  return ((current.spentCents - previous.spentCents) *
          100 /
          previous.spentCents)
      .round();
}
