import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../theme/category_badge.dart';
import '../../../theme/tokens.dart';

/// D01 (R7.2): "Aplicar para outros lançamentos de 'Uber'?". [affected] é
/// quantos "Todos" alcança, contando este. Devolve o alcance, ou nulo se
/// cancelado.
Future<ApplyScope?> showApplyScopeDialog(
  BuildContext context, {
  required String merchant,
  required int affected,
  CategoryRow? from,
  CategoryRow? to,
}) => showDialog<ApplyScope>(
  context: context,
  builder: (context) => _ApplyScopeDialog(
    merchant: merchant,
    affected: affected,
    from: from,
    to: to,
  ),
);

class _ApplyScopeDialog extends StatefulWidget {
  const _ApplyScopeDialog({
    required this.merchant,
    required this.affected,
    this.from,
    this.to,
  });

  final String merchant;
  final int affected;
  final CategoryRow? from;
  final CategoryRow? to;

  @override
  State<_ApplyScopeDialog> createState() => _ApplyScopeDialogState();
}

class _ApplyScopeDialogState extends State<_ApplyScopeDialog> {
  ApplyScope _scope = ApplyScope.thisAndFuture;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final n = widget.affected;
    Widget option(ApplyScope scope, String title, String subtitle) =>
        RadioListTile<ApplyScope>(
          value: scope,
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          subtitle: Text(
            subtitle,
            style: text.bodySmall!.copyWith(color: c.textVariant),
          ),
        );

    return AlertDialog(
      title: Text('Aplicar para outros lançamentos de “${widget.merchant}”?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.to != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _CategoryName(widget.from),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                  _CategoryName(widget.to),
                ],
              ),
            ),
          RadioGroup<ApplyScope>(
            groupValue: _scope,
            onChanged: (v) => setState(() => _scope = v ?? _scope),
            child: Column(
              children: [
                option(
                  ApplyScope.onlyThis,
                  'Só este',
                  'Os outros ficam como estão.',
                ),
                option(
                  ApplyScope.thisAndFuture,
                  'Este e os próximos',
                  'Os próximos com esse nome já chegam assim.',
                ),
                option(
                  ApplyScope.all,
                  'Todos',
                  n == 1
                      ? 'Só existe este por enquanto; os próximos também.'
                      : 'Muda os $n lançamentos com esse nome e os próximos.',
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => Navigator.pop(context, _scope),
          child: const Text('Aplicar'),
        ),
      ],
    );
  }
}

class _CategoryName extends StatelessWidget {
  const _CategoryName(this.category);

  final CategoryRow? category;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CategoryBadge(icon: category?.icon, hue: category?.colorHue, size: 24),
      const SizedBox(width: 8),
      Flexible(child: Text(category?.name ?? 'Sem categoria')),
    ],
  );
}
