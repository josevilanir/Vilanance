import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../budgets/application/tracking_service.dart';
import '../../budgets/presentation/budget_band_label.dart';
import '../../budgets/presentation/limit_drag_bar.dart';
import '../../theme/tokens.dart';

class LimitRow extends StatelessWidget {
  const LimitRow({
    required this.categoryId,
    required this.name,
    required this.spentCents,
    required this.evaluation,
    required this.target,
    required this.limitCents,
    required this.upCents,
    required this.downCents,
    required this.discreet,
    required this.ceilingCents,
    required this.currentLimit,
    required this.onRelease,
    required this.onNudge,
    required this.onType,
    super.key,
  });

  static const _buttonSize = Size(48, 48);

  final String categoryId;
  final String name;
  final int spentCents;
  final BudgetEvaluation? evaluation;
  final BudgetTarget? target;
  final int? limitCents;
  final int? upCents;
  final int? downCents;
  final bool discreet;
  final int? ceilingCents;
  final int Function() currentLimit;
  final ValueChanged<int> onRelease;
  final void Function({required bool up}) onNudge;
  final VoidCallback onType;

  String _money(int cents) => formatBrl(cents, discreet: discreet);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall!.copyWith(color: context.colors.textVariant);
    final limit = limitCents;
    final percent = target?.kind == BudgetKind.percentOfIncome
        ? '${formatBasisPoints(target!.value)} das entradas'
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(name, style: text.titleSmall),
              if (limit != null) _value(limit),
            ],
          ),
          Text(
            ['Gasto ${_money(spentCents)}', ?percent].join(' · '),
            style: muted,
          ),
          if (evaluation case final evaluation?) BudgetBandLabel(evaluation),
          if (limit != null)
            LimitDragBar(
              key: ValueKey(('limit-bar', categoryId)),
              categoryId: categoryId,
              name: name,
              limitCents: limit,
              spentCents: spentCents,
              upCents: upCents,
              downCents: downCents,
              discreet: discreet,
              ceilingCents: ceilingCents,
              currentLimit: currentLimit,
              onRelease: onRelease,
              onNudge: onNudge,
            )
          else if (target != null) ...[
            Text(
              'Aguardando entradas: sem base não dá para arrastar.',
              style: muted,
            ),
            _action(
              'fixed',
              'Trocar para valor fixo',
              'Trocar para valor fixo o limite de $name',
            ),
          ] else
            _action('define', 'Definir limite', 'Definir limite de $name'),
        ],
      ),
    );
  }

  Widget _value(int limit) => Semantics(
    button: true,
    label: 'Editar limite de $name, ${_money(limit)}',
    onTap: onType,
    excludeSemantics: true,
    child: TextButton(
      key: ValueKey(('limit-value', categoryId)),
      style: TextButton.styleFrom(minimumSize: _buttonSize),
      onPressed: onType,
      child: Text(_money(limit)),
    ),
  );

  Widget _action(String key, String label, String semanticLabel) => Align(
    alignment: Alignment.centerLeft,
    child: Semantics(
      button: true,
      label: semanticLabel,
      onTap: onType,
      excludeSemantics: true,
      child: TextButton(
        key: ValueKey(('limit-$key', categoryId)),
        style: TextButton.styleFrom(minimumSize: _buttonSize),
        onPressed: onType,
        child: Text(label),
      ),
    ),
  );
}
