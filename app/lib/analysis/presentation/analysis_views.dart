import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../application/analysis_providers.dart';
import 'category_bars.dart';
import 'category_donut.dart';
import 'category_entries.dart';
import 'category_line.dart';

class AnalysisChartView extends StatelessWidget {
  const AnalysisChartView({
    required this.data,
    required this.side,
    required this.chart,
    required this.selected,
    required this.discreet,
    required this.onSelected,
    super.key,
  });

  final AnalysisData data;
  final LedgerSide side;
  final AnalysisChart chart;
  final AnalysisSelection? selected;
  final bool discreet;
  final ValueChanged<AnalysisSelection> onSelected;

  @override
  Widget build(BuildContext context) {
    final refunded = data.refundedIds(side);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        chart == AnalysisChart.donut ? _donut() : _bars(context),
        if (refunded.isNotEmpty) _refunds(context, refunded),
      ],
    );
  }

  Widget _refunds(BuildContext context, List<String?> ids) {
    const name = 'Estornos além dos gastos';
    final value = formatBrl(data.refundedCents(side), discreet: discreet);
    return CategoryLine(
      key: const Key('refunds-line'),
      leading: Icon(
        Icons.undo_rounded,
        size: 24,
        color: context.colors.textVariant,
      ),
      name: name,
      value: value,
      semanticLabel: '$name, $value',
      selected: selected?.kind == SelectionKind.refunds,
      onTap: () => onSelected(AnalysisSelection.refunds(ids)),
    );
  }

  Widget _donut() {
    final shares = data.shares(side);
    return CategoryDonut(
      shares: shares,
      totalCents: data.totalCents(side),
      categories: data.categories,
      selected: selected == null
          ? null
          : shares.where(selected!.matches).firstOrNull,
      discreet: discreet,
      onSelected: (share) => onSelected(AnalysisSelection.of(share)),
    );
  }

  Widget _bars(BuildContext context) {
    final entries = [
      for (final a in data.amounts(side))
        CategoryBarEntry(
          categoryId: a.categoryId,
          cents: a.cents,
          limitCents: a.limitCents,
          awaitingBase: a.awaitingBase,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatBrl(data.totalCents(side), discreet: discreet),
              key: const Key('analysis-total'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
        ),
        const SizedBox(height: 8),
        CategoryBars(
          entries: entries,
          categories: data.categories,
          selected: selected?.kind != SelectionKind.category
              ? null
              : entries
                    .where((e) => e.categoryId == selected!.categoryId)
                    .firstOrNull,
          discreet: discreet,
          onSelected: (e) =>
              onSelected(AnalysisSelection.category(e.categoryId)),
        ),
      ],
    );
  }
}

class AnalysisEntries extends StatelessWidget {
  const AnalysisEntries({
    required this.data,
    required this.side,
    required this.selected,
    required this.discreet,
    required this.onOpenEntry,
    required this.onOpenStatement,
    super.key,
  });

  final AnalysisData data;
  final LedgerSide side;
  final AnalysisSelection selected;
  final bool discreet;
  final ValueChanged<String> onOpenEntry;
  final VoidCallback onOpenStatement;

  @override
  Widget build(BuildContext context) {
    final entries = data.counted(side, selected.categoryIds);
    return CategoryEntries(
      title: switch (selected.kind) {
        SelectionKind.category => categoryName(
          data.categories[selected.categoryId],
        ),
        SelectionKind.rest => 'Demais',
        SelectionKind.refunds => 'Estornos além dos gastos',
      },
      totalCents: data.sumCents(side, entries),
      entries: entries,
      categories: data.categories,
      accounts: data.accounts,
      discreet: discreet,
      onOpenEntry: onOpenEntry,
      onOpenStatement: onOpenStatement,
    );
  }
}
