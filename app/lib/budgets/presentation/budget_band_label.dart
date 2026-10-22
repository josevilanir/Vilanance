import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// R10.5: Dentro / Atenção / Estourado / Aguardando entradas, com cor e texto
/// (nunca só cor).
class BudgetBandLabel extends StatelessWidget {
  const BudgetBandLabel(this.evaluation, {super.key});

  final BudgetEvaluation evaluation;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final percent = evaluation.percentUsed;
    final (icon, color, label, strong) = switch (evaluation.band) {
      BudgetBand.within => (
        Icons.check_rounded,
        c.textVariant,
        'Dentro',
        false,
      ),
      BudgetBand.attention => (
        Icons.warning_amber_rounded,
        c.warning,
        'Atenção',
        true,
      ),
      BudgetBand.exceeded => (
        Icons.error_outline_rounded,
        c.danger,
        'Estourado',
        true,
      ),
      BudgetBand.awaitingBase => (
        Icons.hourglass_empty_rounded,
        c.textVariant,
        'Aguardando entradas',
        false,
      ),
    };
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            percent == null ? label : '$label · $percent%',
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
              color: color,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
