import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

class CarouselDots extends StatelessWidget {
  const CarouselDots({
    required this.names,
    required this.current,
    required this.onSelected,
    super.key,
  });

  final List<String> names;
  final int current;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (final (i, name) in names.indexed)
        CarouselDot(
          name: name,
          position: i + 1,
          total: names.length,
          isSelected: i == current,
          onTap: () => onSelected(i),
        ),
    ],
  );
}

class CarouselDot extends StatelessWidget {
  const CarouselDot({
    required this.name,
    required this.position,
    required this.total,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  static const _target = 48.0;
  static const _size = 8.0;
  static const _selectedWidth = 20.0;

  final String name;
  final int position;
  final int total;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '$name, página $position de $total',
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: _target,
            child: Center(
              child: Container(
                width: isSelected ? _selectedWidth : _size,
                height: _size,
                decoration: BoxDecoration(
                  color: isSelected ? c.primary : c.textVariant,
                  borderRadius: BorderRadius.circular(_size / 2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
