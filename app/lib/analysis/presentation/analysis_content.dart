import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../theme/v_card.dart';
import '../application/analysis_providers.dart';
import 'analysis_views.dart';

class AnalysisContent extends StatelessWidget {
  const AnalysisContent({
    required this.data,
    required this.side,
    required this.chart,
    required this.selected,
    required this.discreet,
    required this.onSelected,
    required this.onOpenStatement,
    super.key,
  });

  final AnalysisData data;
  final LedgerSide side;
  final AnalysisChart chart;
  final AnalysisSelection? selected;
  final bool discreet;
  final ValueChanged<AnalysisSelection> onSelected;
  final ValueChanged<Set<String?>> onOpenStatement;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty(side)) return _empty();
    final selected = this.selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VCard(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AnalysisChartView(
            data: data,
            side: side,
            chart: chart,
            selected: selected,
            discreet: discreet,
            onSelected: onSelected,
          ),
        ),
        if (selected != null) ...[
          const SizedBox(height: 12),
          VCard(
            key: const Key('category-entries'),
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: AnalysisEntries(
              data: data,
              side: side,
              selected: selected,
              discreet: discreet,
              onOpenEntry: (id) => context.push(Routes.transaction(id)),
              onOpenStatement: () => onOpenStatement(selected.categoryIds),
            ),
          ),
        ],
      ],
    );
  }

  Widget _empty() {
    final month = monthName(data.month);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Text(
        side == LedgerSide.income
            ? 'Nenhuma entrada em $month.'
            : 'Nenhum gasto em $month.',
        textAlign: TextAlign.center,
      ),
    );
  }
}
