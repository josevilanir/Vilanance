import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/dates.dart';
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
    if (data.isEmpty(side)) return _empty();
    return VCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: AnalysisChartView(
        data: data,
        side: side,
        chart: chart,
        selected: selected,
        discreet: discreet,
        onSelected: onSelected,
      ),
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
