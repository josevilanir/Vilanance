import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../budgets/application/limit_draft.dart';
import '../../budgets/application/tracking_service.dart';
import '../../budgets/presentation/limit_keypad_sheet.dart';
import '../../database/database_provider.dart';
import '../../theme/tokens.dart';
import '../../theme/v_card.dart';
import '../application/analysis_providers.dart';
import 'category_line.dart';
import 'limit_row.dart';

const _monthTurnedMessage = 'O mês virou; o limite não foi alterado.';
const _untrackedMessage =
    'Essa categoria saiu dos acompanhados; o limite não foi alterado.';

class LimitsPanel extends ConsumerStatefulWidget {
  const LimitsPanel({
    required this.data,
    required this.discreet,
    required this.onExpired,
    super.key,
  });

  final AnalysisData data;
  final bool discreet;
  final VoidCallback onExpired;

  @override
  ConsumerState<LimitsPanel> createState() => _LimitsPanelState();
}

class _LimitsPanelState extends ConsumerState<LimitsPanel> {
  final _drafts = LimitDrafts();

  Map<String, Budget> get _stored => {
    for (final line in widget.data.tracked.lines)
      line.categoryId: ?line.evaluation?.budget,
  };

  @override
  void didUpdateWidget(LimitsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _drafts.reconcile(_stored);
  }

  void _warn(ScaffoldMessengerState messenger, String message) =>
      messenger.showSnackBar(SnackBar(content: Text(message)));

  TrackedLine? _line(String categoryId) => widget.data.tracked.lines
      .where((l) => l.categoryId == categoryId)
      .firstOrNull;

  Future<void> _apply(String categoryId, int cents) async {
    final messenger = ScaffoldMessenger.of(context);
    final line = _line(categoryId);
    final base = widget.data.baseCents;
    if (line == null) {
      _warn(messenger, _untrackedMessage);
    } else if (refusesPercent(
      _drafts.targetFor(line),
      cents: cents,
      baseCents: base,
    )) {
      _warn(messenger, percentTooSmallMessage);
    } else {
      await _commit(categoryId, _drafts.changeTo(line, cents, base));
    }
  }

  Future<void> _commit(String categoryId, LimitChange? change) async {
    if (change == null) return;
    if (YearMonth.of(ref.read(clockProvider)()) != widget.data.month) {
      _warn(ScaffoldMessenger.of(context), _monthTurnedMessage);
      widget.onExpired();
      return;
    }
    final service = ref.read(trackingServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    final seq = _drafts.add(categoryId, change);
    setState(() {});
    try {
      await service.setBudget(categoryId, change.target);
      _drafts.saved(categoryId, seq);
    } catch (error, stack) {
      debugPrint('Falha ao salvar o limite: ${error.runtimeType}\n$stack');
      _drafts.failed(categoryId, seq);
      _warn(messenger, 'Não consegui salvar o limite.');
    }
    if (mounted) setState(() => _drafts.reconcile(_stored));
  }

  Future<void> _type(TrackedLine line, String name) async {
    final messenger = ScaffoldMessenger.of(context);
    final percent = _drafts.targetFor(line)?.kind == BudgetKind.percentOfIncome;
    final cents = await showLimitKeypad(
      context,
      name: name,
      currentCents: _drafts.limitFor(line),
      percentBaseCents: percent ? widget.data.baseCents : null,
      discreet: widget.discreet,
    );
    if (cents == null) return;
    if (!mounted) return _warn(messenger, _untrackedMessage);
    await _apply(line.categoryId, cents);
  }

  @override
  Widget build(BuildContext context) {
    final names = {
      for (final line in widget.data.tracked.lines)
        line.categoryId: categoryName(widget.data.categories[line.categoryId]),
    };
    final lines = [...widget.data.tracked.lines]
      ..sort((a, b) {
        final bySpent = b.spentCents.compareTo(a.spentCents);
        return bySpent != 0
            ? bySpent
            : names[a.categoryId]!.compareTo(names[b.categoryId]!);
      });
    return VCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            key: const Key('limits-state'),
            container: true,
            liveRegion: true,
            child: Text(
              'Ajustando limites',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (widget.data.percentOverIncome)
            Text(
              'Os tetos em % passam de 100% das entradas.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall!.copyWith(color: context.colors.warning),
            ),
          for (final line in lines) _row(line, names[line.categoryId]!),
        ],
      ),
    );
  }

  Widget _row(TrackedLine line, String name) {
    final id = line.categoryId;
    final base = widget.data.baseCents;
    return LimitRow(
      key: ValueKey(('limit-row', id)),
      categoryId: id,
      name: name,
      spentCents: line.spentCents,
      evaluation: _drafts.evaluationFor(line),
      target: _drafts.targetFor(line),
      limitCents: _drafts.limitFor(line),
      upCents: _drafts.nudge(line, base, up: true)?.limitCents,
      downCents: _drafts.nudge(line, base, up: false)?.limitCents,
      discreet: widget.discreet,
      ceilingCents: _drafts.ceilingFor(line, base),
      currentLimit: () => _drafts.limitFor(line)!,
      onRelease: (cents) => _apply(id, cents),
      onNudge: ({required up}) =>
          _commit(id, _drafts.nudge(line, base, up: up)),
      onType: () => _type(line, name),
    );
  }
}
