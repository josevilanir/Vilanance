import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../database/app_database.dart';
import '../../shell/routes.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/lancar_sheet.dart';

/// Uma categoria acompanhada: valor, barra do teto e faixa (R10.5), com "+"
/// que abre o + Lançar já nela.
class TrackedRow extends StatelessWidget {
  const TrackedRow({
    required this.line,
    required this.category,
    required this.month,
    required this.discreet,
    super.key,
  });

  final TrackedLine line;
  final YearMonth month;
  final CategoryRow category;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final evaluation = line.evaluation;
    final limit = evaluation?.limitCents;
    final value = limit == null
        ? formatBrl(line.spentCents, discreet: discreet)
        : '${formatBrl(line.spentCents, discreet: discreet)} de '
              '${formatBrl(limit, discreet: discreet)}';

    return InkWell(
      onTap: () =>
          context.go(Routes.transactionsInCategory(category.id, month)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategorySquare(hue: category.colorHue),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    category.name,
                    style: text.titleSmall!.copyWith(fontSize: 15),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(value, style: text.bodyMedium),
                IconButton(
                  tooltip: 'Lançar em ${category.name}',
                  icon: Icon(Icons.add_rounded, color: c.primary),
                  onPressed: () =>
                      showLancarSheet(context, categoryId: category.id),
                ),
              ],
            ),
            if (evaluation != null) ...[
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: BudgetBar(
                  fraction: limit == null || limit == 0
                      ? 0
                      : line.spentCents / limit,
                ),
              ),
              const SizedBox(height: 6),
              _BandLabel(evaluation),
            ],
          ],
        ),
      ),
    );
  }
}

/// R10.5: Dentro / Atenção / Estourado / Aguardando entradas, com cor e texto
/// (nunca só cor).
class _BandLabel extends StatelessWidget {
  const _BandLabel(this.evaluation);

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
        Text(
          percent == null ? label : '$label · $percent%',
          style: Theme.of(context).textTheme.labelMedium!.copyWith(
            color: color,
            fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
