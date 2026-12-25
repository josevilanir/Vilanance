import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

Future<bool?> showInstallmentScopeDialog(
  BuildContext context, {
  required int number,
  required int total,
}) => showDialog<bool>(
  context: context,
  builder: (context) => _InstallmentScopeDialog(number: number, total: total),
);

class _InstallmentScopeDialog extends StatefulWidget {
  const _InstallmentScopeDialog({required this.number, required this.total});

  final int number;
  final int total;

  @override
  State<_InstallmentScopeDialog> createState() =>
      _InstallmentScopeDialogState();
}

class _InstallmentScopeDialogState extends State<_InstallmentScopeDialog> {
  var _andNext = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    Widget option(bool andNext, String title, String subtitle) =>
        RadioListTile<bool>(
          value: andNext,
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          subtitle: Text(
            subtitle,
            style: text.bodySmall!.copyWith(color: c.textVariant),
          ),
        );

    return AlertDialog(
      scrollable: true,
      title: const Text('Vale para quais parcelas?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Parcela ${widget.number} de ${widget.total}'),
          RadioGroup<bool>(
            groupValue: _andNext,
            onChanged: (v) => setState(() => _andNext = v ?? _andNext),
            child: Column(
              children: [
                option(false, 'Só esta', 'As outras ficam como estão.'),
                option(
                  true,
                  'Esta e as próximas',
                  'As parcelas seguintes ficam iguais a esta.',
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
          onPressed: () => Navigator.pop(context, _andNext),
          child: const Text('Aplicar'),
        ),
      ],
    );
  }
}
