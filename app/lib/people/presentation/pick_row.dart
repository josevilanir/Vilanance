import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

const _minTouchHeight = 48.0;

class PickRow extends StatelessWidget {
  const PickRow({
    required this.label,
    required this.onTap,
    this.icon,
    this.isSelected = false,
    this.isChecked,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool isSelected;
  final bool? isChecked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge!;
    final leading = switch (isChecked) {
      true => Icons.check_box_rounded,
      false => Icons.check_box_outline_blank_rounded,
      null => icon,
    };
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        checked: isChecked,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minTouchHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  if (leading != null) ...[
                    Icon(leading, color: c.textVariant),
                    const SizedBox(width: 16),
                  ],
                  Expanded(
                    child: Text(
                      label,
                      style: isSelected
                          ? style.copyWith(
                              color: c.primary,
                              fontWeight: FontWeight.w600,
                            )
                          : style,
                    ),
                  ),
                  if (isSelected) Icon(Icons.check_rounded, color: c.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
