import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../application/analysis_providers.dart';

class AnalysisControls extends StatelessWidget {
  const AnalysisControls({
    required this.side,
    required this.chart,
    required this.onSide,
    required this.onChart,
    this.adjust,
    super.key,
  });

  final LedgerSide side;
  final AnalysisChart chart;
  final ValueChanged<LedgerSide> onSide;
  final ValueChanged<AnalysisChart> onChart;
  final Widget? adjust;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AnalysisToggle(
        options: const {
          LedgerSide.expense: 'Gastos',
          LedgerSide.income: 'Entradas',
        },
        selected: side,
        onSelected: onSide,
        isExpanded: true,
      ),
      const SizedBox(height: 8),
      if (adjust case final adjust?)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [_chartToggle(isExpanded: false), adjust],
        )
      else
        _chartToggle(isExpanded: true),
    ],
  );

  Widget _chartToggle({required bool isExpanded}) => AnalysisToggle(
    options: const {AnalysisChart.donut: 'Rosca', AnalysisChart.bars: 'Barras'},
    selected: chart,
    onSelected: onChart,
    isExpanded: isExpanded,
  );
}

class AdjustLimitsButton extends StatelessWidget {
  const AdjustLimitsButton({
    required this.adjusting,
    required this.onPressed,
    super.key,
  });

  final bool adjusting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    key: const Key('adjust-limits'),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12),
    ),
    onPressed: onPressed,
    icon: Icon(adjusting ? Icons.check_rounded : Icons.tune_rounded),
    label: Text(adjusting ? 'Concluir' : 'Ajustar limites'),
  );
}

class AnalysisToggle<T> extends StatelessWidget {
  const AnalysisToggle({
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.isExpanded,
    super.key,
  });

  static const _padding = 2.0;

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(_padding),
    decoration: BoxDecoration(
      color: context.colors.track,
      borderRadius: BorderRadius.circular(VRadius.pill),
    ),
    child: isExpanded
        ? Row(
            spacing: _padding,
            children: [
              for (final option in _options()) Expanded(child: option),
            ],
          )
        : Wrap(spacing: _padding, runSpacing: _padding, children: _options()),
  );

  List<Widget> _options() => [
    for (final MapEntry(key: value, value: label) in options.entries)
      _Option(
        label: label,
        isSelected: value == selected,
        onTap: () => onSelected(value),
      ),
  ];
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(VRadius.pill);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected ? c.surface1 : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: isSelected ? c.text : c.textVariant,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
