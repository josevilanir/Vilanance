import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/dates.dart';
import '../../months/application/selected_month_provider.dart';
import '../../months/presentation/month_selector.dart';
import '../../settings/application/settings_providers.dart';
import '../../shell/routes.dart';
import '../../theme/v_card.dart';
import '../../transactions/application/transaction_filter.dart';
import '../../transactions/application/transactions_list_providers.dart';
import '../application/analysis_providers.dart';
import 'analysis_controls.dart';
import 'analysis_views.dart';

class AnalysisScreen extends ConsumerStatefulWidget {
  const AnalysisScreen({required this.side, this.initial, super.key});

  final LedgerSide side;
  final AnalysisSelection? initial;

  @override
  ConsumerState<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends ConsumerState<AnalysisScreen> {
  late LedgerSide _side = widget.side;
  late AnalysisSelection? _selected = widget.initial;
  AnalysisChart _chart = AnalysisChart.donut;

  void _showStatement(YearMonth month, Set<String?> categoryIds) {
    ref
        .read(transactionFilterProvider.notifier)
        .show(
          month,
          segment: _side == LedgerSide.income
              ? KindSegment.income
              : KindSegment.expense,
          categoryIds: categoryIds,
        );
    context.go(Routes.transactions);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(selectedMonthProvider, (_, _) {
      setState(() => _selected = null);
    });
    final month = ref.watch(selectedMonthProvider);
    final data = ref.watch(analysisProvider);
    final discreet = ref.watch(discreetModeProvider);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: MonthSelector(
          style: Theme.of(
            context,
          ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      body: switch (data) {
        AsyncValue(hasError: true) => const Center(
          child: Text('Não foi possível carregar a análise.'),
        ),
        AsyncValue(:final value?) when value.month == month => _body(
          value,
          discreet,
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _body(AnalysisData data, bool discreet) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      20,
      12,
      20,
      32 + MediaQuery.paddingOf(context).bottom,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnalysisControls(
          side: _side,
          chart: _chart,
          onSide: (side) => setState(() {
            if (side != _side) _selected = null;
            _side = side;
          }),
          onChart: (chart) => setState(() {
            _chart = chart;
            _selected = _selected?.availableIn(data, _side, chart);
          }),
        ),
        const SizedBox(height: 12),
        ..._content(data, discreet),
      ],
    ),
  );

  List<Widget> _content(AnalysisData data, bool discreet) {
    if (data.isEmpty(_side)) {
      final month = monthName(data.month);
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Text(
            _side == LedgerSide.income
                ? 'Nenhuma entrada em $month.'
                : 'Nenhum gasto em $month.',
            textAlign: TextAlign.center,
          ),
        ),
      ];
    }
    final selected = _selected?.availableIn(data, _side, _chart);
    return [
      VCard(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: AnalysisChartView(
          data: data,
          side: _side,
          chart: _chart,
          selected: selected,
          discreet: discreet,
          onSelected: (selection) => setState(() => _selected = selection),
        ),
      ),
      if (selected != null) ...[
        const SizedBox(height: 12),
        VCard(
          key: const Key('category-entries'),
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AnalysisEntries(
            data: data,
            side: _side,
            selected: selected,
            discreet: discreet,
            onOpenEntry: (id) => context.push(Routes.transaction(id)),
            onOpenStatement: () =>
                _showStatement(data.month, selected.categoryIds),
          ),
        ),
      ],
    ];
  }
}
