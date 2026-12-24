import 'package:flutter/material.dart';

import '../../../theme/category_badge.dart';
import '../../../theme/tokens.dart';

const _badgeSize = 48.0;

class CategoryFilterTile extends StatelessWidget {
  const CategoryFilterTile({
    required this.label,
    required this.icon,
    required this.hue,
    required this.width,
    required this.isSelected,
    required this.onTap,
    super.key,
  }) : isAll = false;

  const CategoryFilterTile.all({
    required this.width,
    required this.isSelected,
    required this.onTap,
    super.key,
  }) : label = 'Todas',
       icon = null,
       hue = null,
       isAll = true;

  final String label;
  final String? icon;
  final int? hue;
  final double width;
  final bool isAll;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badge = isAll
        ? Container(
            width: _badgeSize,
            height: _badgeSize,
            decoration: BoxDecoration(
              color: isSelected ? c.primary : c.track,
              borderRadius: BorderRadius.circular(VRadius.pill),
            ),
            child: Icon(
              Icons.list_rounded,
              color: isSelected ? c.onPrimary : c.textVariant,
            ),
          )
        : CategoryBadge(icon: icon, hue: hue, size: _badgeSize);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(VRadius.pill),
          child: SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      badge,
                      if (isSelected && !isAll)
                        const Positioned(
                          right: -6,
                          bottom: -4,
                          child: _Check(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    semanticsLabel: isAll ? 'Todas as categorias' : null,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium!.copyWith(
                      color: isSelected ? c.text : c.textVariant,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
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

class _Check extends StatelessWidget {
  const _Check();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.primary,
        shape: BoxShape.circle,
        border: Border.all(color: c.page, width: 2),
      ),
      child: Icon(Icons.check_rounded, size: 12, color: c.onPrimary),
    );
  }
}
