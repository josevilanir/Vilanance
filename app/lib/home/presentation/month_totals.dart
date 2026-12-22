import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

class MonthTotals extends StatelessWidget {
  const MonthTotals({required this.summary, required this.discreet, super.key});

  final MonthSummary summary;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Figure(
            'Entradas',
            formatBrl(summary.incomeCents, signed: true, discreet: discreet),
            c.positive,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Figure(
            'Saldo',
            formatBrl(summary.balanceCents, discreet: discreet),
            !discreet && summary.balanceCents < 0 ? c.danger : c.text,
          ),
        ),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: text.bodySmall!.copyWith(color: context.colors.textVariant),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: text.headlineSmall!.copyWith(
              fontSize: 18,
              height: 24 / 18,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
