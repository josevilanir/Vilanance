import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/animated_money.dart';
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
            summary.incomeCents,
            c.positive,
            signed: true,
            discreet: discreet,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Figure(
            'Saldo',
            summary.balanceCents,
            !discreet && summary.balanceCents < 0 ? c.danger : c.text,
            discreet: discreet,
          ),
        ),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(
    this.label,
    this.cents,
    this.color, {
    required this.discreet,
    this.signed = false,
  });

  final String label;
  final int cents;
  final Color color;
  final bool discreet;
  final bool signed;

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
          child: AnimatedMoney(
            cents,
            signed: signed,
            discreet: discreet,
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
