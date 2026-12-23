import 'package:flutter/material.dart';

class LancarHeader extends StatelessWidget {
  const LancarHeader({
    required this.income,
    required this.onChanged,
    super.key,
  });

  final bool income;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Gasto')),
                ButtonSegment(value: true, label: Text('Entrada')),
              ],
              selected: {income},
              onSelectionChanged: (selection) => onChanged(selection.single),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Fechar',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}
