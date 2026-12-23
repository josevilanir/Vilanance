import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

class InstallmentsRow extends StatelessWidget {
  const InstallmentsRow({
    required this.cents,
    required this.value,
    required this.onChanged,
    super.key,
  });

  static const _maxInstallments = 24;

  final int cents;
  final int value;
  final ValueChanged<int> onChanged;

  String _label(int n) {
    if (n == 1) return 'À vista';
    if (cents <= 0) return '${n}x';
    return '${n}x de ${formatBrl(splitIntoInstallments(cents, n).last.amountCents)}';
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        const Expanded(child: Text('Parcelas')),
        DropdownButton<int>(
          value: value,
          underline: const SizedBox.shrink(),
          items: [
            for (var n = 1; n <= _maxInstallments; n++)
              DropdownMenuItem(value: n, child: Text(_label(n))),
          ],
          onChanged: (n) => onChanged(n ?? 1),
        ),
      ],
    ),
  );
}
