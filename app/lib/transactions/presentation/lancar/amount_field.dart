import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/tokens.dart';

/// Os dígitos entram pelos centavos: "3", "37", "370", "3700" → 37,00.
class CentsInputFormatter extends TextInputFormatter {
  /// Até R$ 999.999.999,99.
  static const maxDigits = 11;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cents = parseCents(newValue.text);
    if (cents.toString().length > maxDigits) return oldValue;
    final text = cents == 0 ? '' : formatCents(cents);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

int parseCents(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// T06 item 1: o valor em destaque, com o teclado numérico já aberto.
class AmountField extends StatefulWidget {
  const AmountField({
    required this.cents,
    required this.onChanged,
    super.key,
    this.errorText,
  });

  final int cents;
  final ValueChanged<int> onChanged;
  final String? errorText;

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  late final _controller = TextEditingController(
    text: widget.cents == 0 ? '' : formatCents(widget.cents),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Valor', style: text.labelMedium!.copyWith(color: c.textVariant)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              r'R$ ',
              style: text.titleLarge!.copyWith(
                color: c.textVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
            Expanded(
              child: TextField(
                key: const Key('lancar-amount'),
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [CentsInputFormatter()],
                style: text.displayLarge,
                cursorColor: c.primary,
                decoration: InputDecoration(
                  hintText: '0,00',
                  hintStyle: text.displayLarge!.copyWith(color: c.outline),
                  errorText: widget.errorText,
                ),
                onChanged: (v) => widget.onChanged(parseCents(v)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
