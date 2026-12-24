import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../theme/tokens.dart';

String categoryName(CategoryRow? category) => category?.name ?? 'Sem categoria';

class CategoryLine extends StatelessWidget {
  const CategoryLine({
    required this.leading,
    required this.name,
    required this.value,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
    super.key,
    this.detail,
    this.below,
  });

  static const _minHeight = 48.0;
  static const _oneLineWidth = 260.0;

  final Widget leading;
  final String name;
  final String value;
  final String? detail;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(VRadius.control),
      side: selected
          ? BorderSide(color: context.colors.primary, width: 2)
          : BorderSide.none,
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Material(
          type: MaterialType.transparency,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: _content(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(child: _texts(context)),
        ],
      ),
      if (below != null) ...[const SizedBox(height: 8), below!],
    ],
  );

  Widget _texts(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final title = Text(name, style: text.bodyMedium);
    final numbers = Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (detail != null)
          Text(
            detail!,
            style: text.bodySmall!.copyWith(color: context.colors.textVariant),
          ),
        Text(value, style: text.bodyMedium),
      ],
    );
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < _oneLineWidth * scale
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, numbers],
            )
          : Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: 12),
                numbers,
              ],
            ),
    );
  }
}
