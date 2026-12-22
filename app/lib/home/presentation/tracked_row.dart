import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../budgets/presentation/budget_band_label.dart';
import '../../database/app_database.dart';
import '../../shell/routes.dart';
import '../../theme/category_badge.dart';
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
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.go(Routes.transactionsInCategory(category.id, month)),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
      child: Row(
        children: [
          CategoryBadge(icon: category.icon, hue: category.colorHue),
          const SizedBox(width: 12),
          Expanded(child: _details(context)),
          const SizedBox(width: 4),
          _LaunchButton(category),
        ],
      ),
    ),
  );

  Widget _details(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final evaluation = line.evaluation;
    final limit = evaluation?.limitCents;
    final value = limit == null
        ? formatBrl(line.spentCents, discreet: discreet)
        : '${formatBrl(line.spentCents, discreet: discreet)} de '
              '${formatBrl(limit, discreet: discreet)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(context, evaluation),
        if (evaluation != null) ...[
          const SizedBox(height: 6),
          BudgetBar(
            fraction: limit == null || limit == 0 ? 0 : line.spentCents / limit,
            band: evaluation.band,
          ),
          const SizedBox(height: 4),
        ],
        Text(value, style: text.bodySmall!.copyWith(color: c.textVariant)),
      ],
    );
  }

  Widget _heading(BuildContext context, BudgetEvaluation? evaluation) {
    final name = Text(
      category.name,
      style: Theme.of(context).textTheme.titleSmall!.copyWith(fontSize: 15),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (evaluation == null) return name;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        name,
        IntrinsicWidth(child: BudgetBandLabel(evaluation)),
      ],
    );
  }
}

class _LaunchButton extends StatelessWidget {
  const _LaunchButton(this.category);

  static const _targetSize = 44.0;
  static const _circleSize = 32.0;

  final CategoryRow category;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      tooltip: 'Lançar em ${category.name}',
      style: IconButton.styleFrom(
        fixedSize: const Size.square(_targetSize),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: () => showLancarSheet(context, categoryId: category.id),
      icon: SizedBox.square(
        dimension: _circleSize,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.primary.withValues(alpha: 0.11),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.add_rounded, size: 18, color: c.primary),
        ),
      ),
    );
  }
}
