import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/dates.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';
import 'pace_chart.dart';
import 'pace_footer.dart';

class PaceSection extends StatefulWidget {
  const PaceSection({
    required this.month,
    required this.pace,
    required this.discreet,
    super.key,
  });

  final YearMonth month;
  final Pace pace;
  final bool discreet;

  @override
  State<PaceSection> createState() => _PaceSectionState();
}

class _PaceSectionState extends State<PaceSection>
    with AutomaticKeepAliveClientMixin {
  bool _showPrevious = false;

  @override
  bool get wantKeepAlive => _showPrevious;

  void _togglePrevious() {
    setState(() => _showPrevious = !_showPrevious);
    updateKeepAlive();
  }

  String _money(int cents) => formatBrl(cents, discreet: widget.discreet);

  String get _semanticsLabel {
    final curve = widget.pace.curve;
    final projected = widget.pace.projectedCents;
    return [
      'Gasto acumulado em ${monthName(widget.month)} até o dia '
          '${curve.length}: ${_money(curve.lastOrNull ?? 0)}.',
      if (projected != null) 'Projeção até o fim do mês: ${_money(projected)}.',
    ].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final projected = widget.pace.projectedCents;
    final hasPrevious = widget.pace.previousCurve.any((cents) => cents != 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          image: true,
          label: _semanticsLabel,
          child: ExcludeSemantics(
            child: Column(
              children: [
                PaceChart(
                  key: const Key('pace-chart'),
                  month: widget.month,
                  pace: widget.pace,
                  showPrevious: _showPrevious && hasPrevious,
                  discreet: widget.discreet,
                ),
                const SizedBox(height: 4),
                _Axis(widget.month),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        PaceFooter(
          month: widget.month,
          projected: projected == null ? null : _money(projected),
          showPrevious: _showPrevious,
          onToggle: hasPrevious ? _togglePrevious : null,
        ),
      ],
    );
  }
}

class _Axis extends StatelessWidget {
  const _Axis(this.month);

  static const _middleDay = 15;

  final YearMonth month;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.labelSmall!.copyWith(color: context.colors.textVariant);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final label in [
          '1 ${monthShort(month)}',
          '$_middleDay',
          '${month.lastDay.day} ${monthShort(month)}',
        ])
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: style),
            ),
          ),
      ],
    );
  }
}
