import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../theme/category_badge.dart';
import '../../../theme/choice_sheet.dart';
import '../../../theme/tokens.dart';

class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    required this.primary,
    required this.others,
    required this.selectedId,
    required this.onSelected,
    super.key,
    this.errorText,
  });

  static const _badgeSize = 48.0;
  static const _choiceLeadingSize = 32.0;
  static const _rowSpacing = 8.0;
  static const _minTileWidth = 72.0;
  static const _minColumns = 2;
  static const _maxColumns = 4;

  final List<CategoryRow> primary;
  final List<CategoryRow> others;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final String? errorText;

  int _columnCount(double maxWidth, TextScaler scaler) =>
      (maxWidth / scaler.scale(_minTileWidth)).floor().clamp(
        _minColumns,
        _maxColumns,
      );

  Future<void> _openOthers(BuildContext context) async {
    final picked = await showChoiceSheet<String?>(
      context,
      title: 'Outras categorias',
      current: selectedId,
      options: <Choice<String?>>[
        for (final category in others)
          (
            value: category.id,
            label: category.name,
            leading: CategoryBadge(
              icon: category.icon,
              hue: category.colorHue,
              size: _choiceLeadingSize,
            ),
          ),
      ],
    );
    if (!context.mounted) return;
    if (picked?.value case final id?) {
      onSelected(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    final selectedOther = others
        .where((category) => category.id == selectedId)
        .firstOrNull;
    final items = <Widget>[
      for (final category in primary)
        _CategoryTile(
          key: Key('category-${category.name}'),
          label: category.name,
          icon: category.icon,
          hue: category.colorHue,
          badgeSize: _badgeSize,
          selected: category.id == selectedId,
          onTap: () => onSelected(category.id),
        ),
      if (others.isNotEmpty)
        _CategoryTile(
          key: const Key('category-more'),
          label: selectedOther?.name ?? 'Mais',
          semanticLabel: selectedOther == null
              ? 'Mais categorias'
              : '${selectedOther.name}, mais categorias',
          icon: selectedOther?.icon ?? 'more_horiz',
          hue: selectedOther?.colorHue,
          badgeSize: _badgeSize,
          selected: selectedOther != null,
          onTap: () async {
            await _openOthers(context);
          },
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (items.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = _columnCount(constraints.maxWidth, scaler);
              final rows = <Widget>[];
              for (var i = 0; i < items.length; i += columns) {
                final end = i + columns;
                final rowItems = items.sublist(
                  i,
                  end > items.length ? items.length : end,
                );
                if (i > 0) {
                  rows.add(const SizedBox(height: _rowSpacing));
                }
                rows.add(
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var col = 0; col < columns; col++)
                        Expanded(
                          child: col < rowItems.length
                              ? rowItems[col]
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              );
            },
          ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              liveRegion: true,
              child: Text(
                errorText!,
                style: text.labelMedium!.copyWith(color: c.danger),
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.hue,
    required this.badgeSize,
    required this.selected,
    required this.onTap,
    super.key,
    this.semanticLabel,
  });

  static const _minTarget = 44.0;
  static const _labelGap = 6.0;

  final String label;
  final String? semanticLabel;
  final String icon;
  final int? hue;
  final double badgeSize;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel ?? label,
      child: InkWell(
        borderRadius: BorderRadius.circular(VRadius.pill),
        onTap: onTap,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: _minTarget,
              minHeight: _minTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BadgeWithSelection(
                    icon: icon,
                    hue: hue,
                    size: badgeSize,
                    selected: selected,
                  ),
                  const SizedBox(height: _labelGap),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: text.labelMedium!.copyWith(
                      color: selected ? c.primary : c.text,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeWithSelection extends StatelessWidget {
  const _BadgeWithSelection({
    required this.icon,
    required this.hue,
    required this.size,
    required this.selected,
  });

  static const _borderWidth = 2.0;
  static const _checkSize = 20.0;
  static const _checkIconSize = 12.0;
  static const _checkOffset = -4.0;

  final String icon;
  final int? hue;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badge = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.35),
        border: selected
            ? Border.all(color: c.primary, width: _borderWidth)
            : null,
      ),
      child: CategoryBadge(icon: icon, hue: hue, size: size),
    );
    if (!selected) return badge;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        badge,
        Positioned(
          right: _checkOffset,
          bottom: _checkOffset,
          child: SizedBox.square(
            dimension: _checkSize,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.primary,
                shape: BoxShape.circle,
                border: Border.all(color: c.surface2, width: _borderWidth),
              ),
              child: Icon(
                Icons.check_rounded,
                size: _checkIconSize,
                color: c.onPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
