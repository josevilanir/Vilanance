import 'package:finance_core/finance_core.dart';

import '../../budgets/application/tracking_service.dart';

typedef LimitChange = ({BudgetTarget target, int limitCents});

BudgetTarget targetOf(Budget budget) => switch (budget.kind) {
  BudgetKind.percentOfIncome => BudgetTarget.percent(budget.basisPoints!),
  BudgetKind.fixedAmount => BudgetTarget.fixed(budget.amountCents!),
};

int draggedLimit({required int start, required int raw}) {
  final snapped = snapLimit(raw);
  return (raw - start).abs() <= (raw - snapped).abs() ? start : snapped;
}

bool refusesPercent(
  BudgetTarget? current, {
  required int cents,
  required int? baseCents,
}) =>
    current?.kind == BudgetKind.percentOfIncome &&
    baseCents != null &&
    !canBePercentOf(cents, baseCents);

LimitChange? limitChange({
  required BudgetTarget? current,
  required int cents,
  required int? baseCents,
}) {
  if (refusesPercent(current, cents: cents, baseCents: baseCents)) return null;
  final LimitChange change;
  if (current?.kind == BudgetKind.percentOfIncome && baseCents != null) {
    final points = basisPointsOf(cents, baseCents)!;
    change = (
      target: BudgetTarget.percent(points),
      limitCents: percentOfCents(baseCents, points),
    );
  } else {
    change = (target: BudgetTarget.fixed(cents), limitCents: cents);
  }
  return current != null && _same(current, change.target) ? null : change;
}

LimitChange? nudgedLimit({
  required BudgetTarget? current,
  required int limitCents,
  required int? baseCents,
  required bool up,
}) {
  var cents = limitCents;
  while (true) {
    final next = nudgeLimit(cents, up: up);
    if (up ? next <= cents : next >= cents) return null;
    final change = limitChange(
      current: current,
      cents: next,
      baseCents: baseCents,
    );
    if (change != null) return change;
    cents = next;
  }
}

bool _same(BudgetTarget a, BudgetTarget b) =>
    a.kind == b.kind && a.value == b.value;

class LimitDrafts {
  final _drafts = <String, ({int seq, LimitChange change, bool saved})>{};
  int _seq = 0;

  LimitChange? of(String categoryId) => _drafts[categoryId]?.change;

  BudgetTarget? targetFor(TrackedLine line) {
    final drafted = of(line.categoryId);
    if (drafted != null) return drafted.target;
    final evaluation = line.evaluation;
    return evaluation == null ? null : targetOf(evaluation.budget);
  }

  int? limitFor(TrackedLine line) =>
      of(line.categoryId)?.limitCents ?? line.evaluation?.limitCents;

  BudgetEvaluation? evaluationFor(TrackedLine line) {
    final evaluation = line.evaluation;
    final limit = limitFor(line);
    if (evaluation == null || limit == null) return null;
    return BudgetEvaluation(
      budget: evaluation.budget,
      spentCents: line.spentCents,
      limitCents: limit,
      basis: evaluation.basis,
      band: bandFor(line.spentCents, limit),
    );
  }

  LimitChange? changeTo(TrackedLine line, int cents, int? baseCents) =>
      limitChange(current: targetFor(line), cents: cents, baseCents: baseCents);

  LimitChange? nudge(TrackedLine line, int? baseCents, {required bool up}) {
    final limit = limitFor(line);
    return limit == null
        ? null
        : nudgedLimit(
            current: targetFor(line),
            limitCents: limit,
            baseCents: baseCents,
            up: up,
          );
  }

  int add(String categoryId, LimitChange change) {
    _drafts[categoryId] = (seq: ++_seq, change: change, saved: false);
    return _seq;
  }

  void saved(String categoryId, int seq) {
    final draft = _drafts[categoryId];
    if (draft?.seq != seq) return;
    _drafts[categoryId] = (seq: seq, change: draft!.change, saved: true);
  }

  void failed(String categoryId, int seq) {
    if (_drafts[categoryId]?.seq == seq) _drafts.remove(categoryId);
  }

  void reconcile(Map<String, Budget> stored) =>
      _drafts.removeWhere((categoryId, draft) {
        final budget = stored[categoryId];
        return draft.saved &&
            budget != null &&
            _same(targetOf(budget), draft.change.target);
      });
}
