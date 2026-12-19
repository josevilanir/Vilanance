import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/money_input.dart';

/// Dia de fechamento ou de vencimento do cartão (1 a 31). T01 e T08.
class BillingDayField extends StatelessWidget {
  const BillingDayField({
    required this.label,
    required this.initial,
    required this.onChanged,
    super.key,
  });

  final String label;
  final int? initial;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: initial?.toString(),
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
    ],
    decoration: InputDecoration(labelText: label),
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (v) {
      final day = int.tryParse(v ?? '');
      return day == null || day < 1 || day > 31 ? 'De 1 a 31' : null;
    },
    onTapOutside: dismissNumericKeyboard,
    onChanged: (v) => onChanged(int.tryParse(v)),
  );
}

/// Uma escolha entre poucas opções (instituição, tipo). Sem [onSelected], só
/// mostra a atual.
class ChoiceChipsRow<T> extends StatelessWidget {
  const ChoiceChipsRow({
    required this.values,
    required this.selected,
    required this.label,
    super.key,
    this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      for (final v in values)
        ChoiceChip(
          label: Text(label(v)),
          selected: v == selected,
          onSelected: onSelected == null ? null : (_) => onSelected!(v),
        ),
    ],
  );
}
