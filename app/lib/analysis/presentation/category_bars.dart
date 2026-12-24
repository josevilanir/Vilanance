import 'dart:math';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../theme/budget_bar.dart';
import '../../theme/category_badge.dart';
import '../../theme/category_color.dart';
import '../../theme/tokens.dart';
import 'category_line.dart';

@immutable
class CategoryBarEntry {
  const CategoryBarEntry({
    required this.categoryId,
    required this.cents,
    this.limitCents,
    this.awaitingBase = false,
  });

  static const awaitingLabel = 'Aguardando entradas';

  final String? categoryId;
  final int cents;
  final int? limitCents;
  final bool awaitingBase;
}

class CategoryBars extends StatelessWidget {
  const CategoryBars({
    required this.entries,
    required this.categories,
    required this.selected,
    required this.onSelected,
    super.key,
    this.discreet = false,
  });

  final List<CategoryBarEntry> entries;
  final Map<String, CategoryRow> categories;
  final CategoryBarEntry? selected;
  final ValueChanged<CategoryBarEntry> onSelected;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final scale = entries.fold(
      1,
      (top, e) => max(top, max(e.cents, e.limitCents ?? 0)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final entry in entries) _line(context, entry, scale)],
    );
  }

  Widget _line(BuildContext context, CategoryBarEntry entry, int scale) {
    final category = categories[entry.categoryId];
    final name = categoryName(category);
    final value = formatBrl(entry.cents, discreet: discreet);
    final limit = entry.limitCents;
    return CategoryLine(
      key: ValueKey(('category-bar', entry.categoryId)),
      leading: CategoryBadge(
        icon: category?.icon,
        hue: category?.colorHue,
        size: 32,
      ),
      name: name,
      value: value,
      semanticLabel: [
        name,
        value,
        if (limit != null) 'limite ${formatBrl(limit, discreet: discreet)}',
        if (limit != null && entry.cents > limit) 'acima do limite',
        if (entry.awaitingBase) CategoryBarEntry.awaitingLabel,
      ].join(', '),
      selected: selected != null && selected!.categoryId == entry.categoryId,
      onTap: () => onSelected(entry),
      below: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LimitedBar(
            fraction: entry.cents / scale,
            limitFraction: limit == null ? null : limit / scale,
            color: categoryColor(
              category?.colorHue,
              Theme.of(context).brightness,
            ),
          ),
          if (entry.awaitingBase)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                CategoryBarEntry.awaitingLabel,
                style: Theme.of(context).textTheme.bodySmall!.copyWith(
                  color: context.colors.textVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LimitedBar extends StatelessWidget {
  const _LimitedBar({
    required this.fraction,
    required this.limitFraction,
    required this.color,
  });

  static const _markWidth = 4.0;
  static const _markOutline = 1.0;
  static const _markOverhang = 3.0;

  final double fraction;
  final double? limitFraction;
  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      clipBehavior: Clip.none,
      children: [
        BudgetBar(fraction: fraction, color: color),
        if (limitFraction != null)
          Positioned(
            key: const ValueKey('limit-mark'),
            left: (box.maxWidth * limitFraction! - _markWidth / 2).clamp(
              0,
              box.maxWidth - _markWidth,
            ),
            top: -_markOverhang,
            bottom: -_markOverhang,
            width: _markWidth,
            child: ColoredBox(
              color: context.colors.page,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _markOutline),
                child: ColoredBox(color: context.colors.text),
              ),
            ),
          ),
      ],
    ),
  );
}
