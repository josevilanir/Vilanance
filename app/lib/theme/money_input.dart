import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

TapRegionCallback? get dismissNumericKeyboard =>
    defaultTargetPlatform == TargetPlatform.iOS
    ? (_) => FocusManager.instance.primaryFocus?.unfocus()
    : null;

/// Campo de valor em reais para formulários (teto, renda de referência).
/// Vazio = nulo.
class MoneyField extends StatefulWidget {
  const MoneyField({
    required this.cents,
    required this.onChanged,
    super.key,
    this.label,
    this.hint,
  });

  final int? cents;
  final ValueChanged<int?> onChanged;
  final String? label;
  final String? hint;

  @override
  State<MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<MoneyField> {
  late final _controller = TextEditingController(
    text: (widget.cents ?? 0) == 0 ? '' : formatCents(widget.cents!),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    keyboardType: TextInputType.number,
    inputFormatters: [CentsInputFormatter()],
    decoration: InputDecoration(
      labelText: widget.label,
      hintText: widget.hint,
      prefixText: r'R$ ',
    ),
    onTapOutside: dismissNumericKeyboard,
    onChanged: (v) {
      final cents = parseCents(v);
      widget.onChanged(cents == 0 ? null : cents);
    },
  );
}
