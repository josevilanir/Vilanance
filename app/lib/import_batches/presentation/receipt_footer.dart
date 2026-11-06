import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Rodapé fixo do recebimento: uma única ação, "Confirmar e fechar período".
class ReceiptFooter extends StatelessWidget {
  const ReceiptFooter({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;

  /// Nulo desabilita (enquanto grava).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.divider)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: onPressed, child: Text(label)),
        ),
      ),
    ),
  );
}
