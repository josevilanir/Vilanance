import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/budgets_screen_providers.dart';
import 'budget_band_label.dart';
import 'budget_texts.dart';

/// T12: uma categoria acompanhada, com teto (ou "Sem teto"), barra do mês e
/// as ações editar teto / deixar de acompanhar.
class TrackedBudgetTile extends StatelessWidget {
  const TrackedBudgetTile({
    required this.line,
    required this.discreet,
    required this.onEdit,
    required this.onUntrack,
    super.key,
  });

  final BudgetLine line;
  final bool discreet;
  final VoidCallback onEdit;
  final VoidCallback onUntrack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final evaluation = line.evaluation;
    final limit = evaluation?.limitCents;
    final spent = formatBrl(line.spentCents, discreet: discreet);
    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategorySquare(hue: line.category.colorHue),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(line.category.name, style: text.titleSmall),
                      Text(switch (line.budget) {
                        null => 'Sem teto',
                        final b => budgetDescription(b, discreet: discreet),
                      }, style: text.bodySmall!.copyWith(color: c.textVariant)),
                    ],
                  ),
                ),
                PopupMenuButton<VoidCallback>(
                  tooltip: 'Ações de ${line.category.name}',
                  onSelected: (action) => action(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: onEdit,
                      child: const Text('Editar teto'),
                    ),
                    PopupMenuItem(
                      value: onUntrack,
                      child: const Text('Deixar de acompanhar'),
                    ),
                  ],
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (evaluation != null) ...[
                    const SizedBox(height: 4),
                    BudgetBar(
                      fraction: limit == null || limit == 0
                          ? 0
                          : line.spentCents / limit,
                      band: evaluation.band,
                    ),
                  ],
                  const SizedBox(height: 6),
                  // Valor na linha da faixa: o nome nunca é espremido.
                  Row(
                    children: [
                      Expanded(
                        child: evaluation == null
                            ? const SizedBox.shrink()
                            : BudgetBandLabel(evaluation),
                      ),
                      Text(
                        limit == null
                            ? spent
                            : '$spent de ${formatBrl(limit, discreet: discreet)}',
                        style: text.bodyMedium,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// T12: categoria não acompanhada, com o gasto do mês e "Acompanhar".
class UntrackedBudgetTile extends StatelessWidget {
  const UntrackedBudgetTile({
    required this.line,
    required this.discreet,
    required this.onTrack,
    super.key,
  });

  final BudgetLine line;
  final bool discreet;
  final VoidCallback onTrack;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: CategorySquare(hue: line.category.colorHue),
    title: Text(line.category.name),
    subtitle: Text(
      'Neste mês: ${formatBrl(line.spentCents, discreet: discreet)}',
    ),
    trailing: TextButton(
      onPressed: onTrack,
      child: Text(
        'Acompanhar',
        semanticsLabel: 'Acompanhar ${line.category.name}',
      ),
    ),
  );
}
