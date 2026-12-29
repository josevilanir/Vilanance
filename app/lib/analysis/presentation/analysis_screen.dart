import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../database/database_provider.dart';
import '../../months/application/selected_month_provider.dart';
import '../../months/presentation/month_selector.dart';
import '../../settings/application/settings_providers.dart';
import '../../shell/routes.dart';
import '../../transactions/application/transaction_filter.dart';
import '../../transactions/application/transactions_list_providers.dart';
import '../application/analysis_providers.dart';
import 'analysis_content.dart';
import 'analysis_controls.dart';
import 'category_entries_sheet.dart';
import 'limits_panel.dart';

class AnalysisScreen extends ConsumerStatefulWidget {
  const AnalysisScreen({required this.side, this.initial, super.key});

  final LedgerSide side;
  final AnalysisSelection? initial;

  @override
  ConsumerState<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends ConsumerState<AnalysisScreen> {
  late LedgerSide _side = widget.side;
  late AnalysisSelection? _initial = widget.initial;
  AnalysisSelection? _selected;
  AnalysisChart _chart = AnalysisChart.donut;
  bool _adjusting = false;

  void _openInitial(AnalysisData data) {
    final initial = _initial?.availableIn(data, _side, _chart);
    _initial = null;
    if (initial == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openEntries(data.month, initial);
    });
  }

  Future<void> _openEntries(
    YearMonth month,
    AnalysisSelection selection,
  ) async {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    setState(() => _selected = selection);
    await showCategoryEntriesSheet(
      context,
      side: _side,
      chart: _chart,
      selection: selection,
      onOpenStatement: (categoryIds) => _showStatement(month, categoryIds),
    );
    if (mounted) setState(() => _selected = null);
  }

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
      setState(() {
        _initial = null;
        _selected = null;
        _adjusting = false;
      });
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

  Widget _body(AnalysisData data, bool discreet) {
    _openInitial(data);
    return SingleChildScrollView(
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
              if (side != _side) _adjusting = false;
              _side = side;
            }),
            onChart: (chart) => setState(() {
              _adjusting = false;
              _chart = chart;
            }),
            adjust: _canAdjust(data)
                ? AdjustLimitsButton(
                    adjusting: _adjusting,
                    onPressed: () => setState(() {
                      _adjusting = !_adjusting;
                    }),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          if (_adjusting && _canAdjust(data))
            LimitsPanel(
              data: data,
              discreet: discreet,
              onExpired: () => setState(() => _adjusting = false),
            )
          else
            AnalysisContent(
              data: data,
              side: _side,
              chart: _chart,
              selected: _selected?.availableIn(data, _side, _chart),
              discreet: discreet,
              onSelected: (selection) => _openEntries(data.month, selection),
            ),
        ],
      ),
    );
  }

  bool _canAdjust(AnalysisData data) =>
      _side == LedgerSide.expense &&
      data.month == YearMonth.of(ref.watch(clockProvider)()) &&
      data.tracked.lines.isNotEmpty;
}
