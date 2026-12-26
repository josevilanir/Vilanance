import 'package:flutter/material.dart';

import '../../theme/components.dart';

class PersonHeader extends StatelessWidget {
  const PersonHeader({
    required this.lines,
    required this.isArchived,
    required this.isEmpty,
    required this.onCharge,
    required this.onWaive,
    super.key,
  });

  final List<String> lines;
  final bool isArchived;
  final bool isEmpty;
  final VoidCallback? onCharge;
  final VoidCallback? onWaive;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(lines.first, style: text.titleLarge),
              for (final line in lines.skip(1))
                Text(line, style: text.bodyMedium),
              if (isArchived) Text('Arquivada', style: text.bodyMedium),
              if (onCharge != null || onWaive != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      if (onCharge != null)
                        FilledButton(
                          onPressed: onCharge,
                          child: const Text('Cobrar'),
                        ),
                      if (onWaive != null)
                        TextButton(
                          onPressed: onWaive,
                          child: const Text('Não vou receber'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Nenhuma compra marcada ainda. Abra um lançamento no Extrato e '
              'toque em "De quem é".',
            ),
          )
        else
          const Overline('Lançamentos', height: 40),
      ],
    );
  }
}
