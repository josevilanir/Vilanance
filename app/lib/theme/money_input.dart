import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Os dígitos entram pelos centavos: "3", "37", "370", "3700" → 37,00.
class CentsInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cents = parseCents(newValue.text);
    if (cents.toString().length > maxAmountDigits) return oldValue;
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
