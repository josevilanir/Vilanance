import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/components.dart';
import '../../../theme/tokens.dart';
import '../../application/lancar_controller.dart';

/// T06 item 3 (R9.10 / R10.9): "Lazer: R$ 280,00 → R$ 317,00 de R$ 450,00
/// (70%)". Some quando a categoria não tem teto no mês.
class BudgetPreviewCard extends ConsumerStatefulWidget {
  const BudgetPreviewCard({
    required this.categoryId,
    required this.categoryName,
    required this.date,
    required this.cents,
    super.key,
  });

  final String categoryId;
  final String categoryName;
  final DateTime date;
  final int cents;

  @override
  ConsumerState<BudgetPreviewCard> createState() => _BudgetPreviewCardState();
}

typedef _ShownPreview = ({
  (String, int, int) scope,
  String categoryName,
  BudgetPreview preview,
  int cents,
});

class _BudgetPreviewCardState extends ConsumerState<BudgetPreviewCard> {
  _ShownPreview? _last;

  @override
  void didUpdateWidget(BudgetPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categoryId != widget.categoryId ||
        oldWidget.date.year != widget.date.year ||
        oldWidget.date.month != widget.date.month) {
      _last = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = (widget.categoryId, widget.date.year, widget.date.month);
    final asyncPreview = ref.watch(
      budgetPreviewProvider((
        categoryId: widget.categoryId,
        date: widget.date,
        cents: widget.cents,
      )),
    );
    switch (asyncPreview) {
      case AsyncValue(hasError: true):
        _last = null;
      case AsyncData(:final value):
        _last = value == null
            ? null
            : (
                scope: scope,
                categoryName: widget.categoryName,
                preview: value,
                cents: widget.cents,
              );
      case _:
        if (_last?.scope != scope) _last = null;
    }

    final shown = _last;
    if (shown == null) return const SizedBox.shrink();

    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final preview = shown.preview;
    final before = preview.before;
    final after = preview.after;
    final limit = after.limitCents;

    final String line;
    if (limit == null) {
      line = '${shown.categoryName}: aguardando entradas para calcular o teto';
    } else {
      final change = shown.cents > 0
          ? '${formatBrl(before.spentCents)} → ${formatBrl(after.spentCents)}'
          : formatBrl(before.spentCents);
      line =
          '${shown.categoryName}: $change de ${formatBrl(limit)} '
          '(${after.percentUsed}%)';
    }

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface1,
        border: Border.all(color: c.divider),
        borderRadius: BorderRadius.circular(VRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(line, style: text.bodyMedium),
          if (limit != null && limit > 0) ...[
            const SizedBox(height: 8),
            BudgetBar(
              key: ValueKey(shown.scope),
              fraction: before.spentCents / limit,
              extraFraction: (after.spentCents - before.spentCents) / limit,
              band: after.band,
              vibrateOnExceed: true,
            ),
          ],
          if (preview.changesBand && after.band == BudgetBand.exceeded)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Este gasto estoura o teto.',
                style: text.labelMedium!.copyWith(
                  color: c.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
