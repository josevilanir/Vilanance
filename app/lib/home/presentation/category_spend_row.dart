import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../theme/category_badge.dart';
import '../../theme/tokens.dart';

class CategorySpendRow extends StatelessWidget {
  const CategorySpendRow({
    required this.category,
    required this.percent,
    required this.value,
    required this.onTap,
    super.key,
  });

  static const _minHeight = 44.0;
  static const _oneLineWidth = 230.0;
  static const _shareWidth = 40.0;
  static const _amountWidth = 96.0;

  final CategoryRow? category;
  final int percent;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                CategoryBadge(
                  icon: category?.icon,
                  hue: category?.colorHue,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(child: _content(context)),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final isTracked = category?.tracked ?? false;
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category?.name ?? 'Sem categoria',
          style: text.bodyMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (isTracked)
          Text(
            'Acompanhada',
            style: text.labelSmall!.copyWith(color: c.primary),
          ),
      ],
    );
    final share = Text(
      '$percent%',
      style: text.bodySmall!.copyWith(color: c.textVariant),
    );
    final amount = Text(value, style: text.bodyMedium);

    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < _oneLineWidth * scale
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name,
                Wrap(spacing: 12, children: [share, amount]),
              ],
            )
          : Row(
              children: [
                Expanded(child: name),
                _column(_shareWidth * scale, share),
                _column(_amountWidth * scale, amount),
              ],
            ),
    );
  }

  Widget _column(double width, Widget child) => SizedBox(
    width: width,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: child,
    ),
  );
}
