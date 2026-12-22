import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../budgets/presentation/budget_band_label.dart';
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
                  band: evaluation.band,
                ),
              ),
              const SizedBox(height: 6),
              BudgetBandLabel(evaluation),
            ],
          ],
        ),
      ),
    );
  }
}
