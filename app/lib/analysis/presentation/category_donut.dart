import 'dart:math';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../theme/category_color.dart';
import '../../theme/tokens.dart';
import 'category_line.dart';
import 'donut_legend_mark.dart';
import 'donut_painter.dart';

class CategoryDonut extends StatelessWidget {
  const CategoryDonut({
    required this.shares,
    required this.totalCents,
    required this.categories,
    required this.selected,
    required this.onSelected,
    super.key,
    this.discreet = false,
  });

  static const _maxSide = 240.0;
  static const _holePadding = 8.0;

  final List<CategoryShare> shares;
  final int totalCents;
  final Map<String, CategoryRow> categories;
  final CategoryShare? selected;
  final ValueChanged<CategoryShare> onSelected;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final colors = [for (final share in shares) _color(context, share)];
    final sum = shares.fold(0, (total, share) => total + share.cents);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ring(context, colors),
        const SizedBox(height: 16),
        for (final share in shares)
          _line(context, share, (share.cents * 100 / sum).round()),
      ],
    );
  }

  Widget _ring(BuildContext context, List<Color> colors) => LayoutBuilder(
    builder: (context, box) {
      final side = min(box.maxWidth, _maxSide);
      final values = [for (final share in shares) share.cents];
      final index = shares.indexWhere(_isSelected);
      final style = DefaultTextStyle.of(
        context,
      ).style.merge(Theme.of(context).textTheme.headlineMedium);
      final value = formatBrl(totalCents, discreet: discreet);
      final total = Text(value, style: style, maxLines: 1, softWrap: false);
      final fits = _fitsInHole(context, value, style, side);
      return Column(
        children: [
          if (!fits) ...[
            FittedBox(fit: BoxFit.scaleDown, child: total),
            const SizedBox(height: 8),
          ],
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: (details) {
              final geometry = DonutGeometry(side: side, values: values);
              final tapped = geometry.sliceAt(details.localPosition);
              if (tapped != null) onSelected(shares[tapped]);
            },
            child: SizedBox.square(
              dimension: side,
              child: CustomPaint(
                key: const ValueKey('donut-ring'),
                painter: DonutPainter(
                  values: values,
                  colors: colors,
                  selected: index < 0 ? null : index,
                  emptyColor: context.colors.track,
                ),
                child: fits ? Center(child: total) : null,
              ),
            ),
          ),
        ],
      );
    },
  );

  bool _fitsInHole(
    BuildContext context,
    String value,
    TextStyle style,
    double side,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    final hole =
        side -
        DonutGeometry.selectedThickness -
        DonutGeometry.thickness -
        _holePadding * 2;
    return width <= hole;
  }

  Widget _line(BuildContext context, CategoryShare share, int percent) {
    final name = switch (share) {
      SingleCategoryShare(:final categoryId) => categoryName(
        categories[categoryId],
      ),
      RestShare() => 'Demais',
    };
    final value = formatBrl(share.cents, discreet: discreet);
    return CategoryLine(
      key: ValueKey(('donut-line', _identity(share))),
      leading: _mark(context, share),
      name: name,
      value: value,
      detail: '$percent%',
      semanticLabel: '$name, $value, $percent%',
      selected: _isSelected(share),
      onTap: () => onSelected(share),
    );
  }

  Widget _mark(BuildContext context, CategoryShare share) {
    final color = _color(context, share);
    return switch (share) {
      SingleCategoryShare(:final categoryId) =>
        categories[categoryId] == null
            ? DonutLegendMark.uncategorized(color)
            : DonutLegendMark.category(categories[categoryId]!),
      RestShare() => DonutLegendMark.rest(color),
    };
  }

  Color _color(BuildContext context, CategoryShare share) => switch (share) {
    SingleCategoryShare(:final categoryId) => categoryColor(
      categories[categoryId]?.colorHue,
      Theme.of(context).brightness,
    ),
    RestShare() => Color.lerp(
      context.colors.textVariant,
      context.colors.text,
      0.5,
    )!,
  };

  bool _isSelected(CategoryShare share) =>
      selected != null && _identity(share) == _identity(selected!);

  (bool, String?) _identity(CategoryShare share) => switch (share) {
    SingleCategoryShare(:final categoryId) => (false, categoryId),
    RestShare() => (true, null),
  };
}
