import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../theme/category_badge.dart';

class DonutLegendMark extends StatelessWidget {
  const DonutLegendMark.category(CategoryRow this.category, {super.key})
    : icon = null,
      color = null;

  const DonutLegendMark.uncategorized(Color this.color, {super.key})
    : category = null,
      icon = Icons.circle_outlined;

  const DonutLegendMark.rest(Color this.color, {super.key})
    : category = null,
      icon = Icons.workspaces_rounded;

  static const _size = 24.0;

  final CategoryRow? category;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => category == null
      ? Icon(icon, size: _size, color: color)
      : CategoryBadge(
          icon: category!.icon,
          hue: category!.colorHue,
          size: _size,
        );
}
