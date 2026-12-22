import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../theme/category_badge.dart';
import '../../../theme/tokens.dart';

/// T06 item 2: acompanhadas numa linha; "Outras categorias" recolhidas, mas
/// não bloqueadas (R3.5). Em entrada, só as categorias de entrada.
class CategoryPicker extends StatefulWidget {
  const CategoryPicker({
    required this.primary,
    required this.others,
    required this.selectedId,
    required this.onSelected,
    super.key,
    this.errorText,
  });

  final List<CategoryRow> primary;
  final List<CategoryRow> others;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final String? errorText;

  @override
  State<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<CategoryPicker> {
  late bool _showOthers = widget.others.any((c) => c.id == widget.selectedId);

  Widget _chip(CategoryRow category) => ChoiceChip(
    key: Key('category-${category.name}'),
    label: Text(category.name),
    avatar: CategoryBadge(
      icon: category.icon,
      hue: category.colorHue,
      size: 24,
    ),
    selected: category.id == widget.selectedId,
    onSelected: (_) => widget.onSelected(category.id),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Categoria',
          style: text.labelMedium!.copyWith(color: c.textVariant),
        ),
        const SizedBox(height: 8),
        if (widget.primary.isEmpty && widget.others.isNotEmpty)
          Text(
            'Nenhuma categoria acompanhada.',
            style: text.bodySmall!.copyWith(color: c.textVariant),
          ),
        // Quebra a linha em vez de rolar: nenhuma acompanhada fica escondida.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final category in widget.primary) _chip(category)],
        ),
        if (widget.others.isNotEmpty) ...[
          TextButton.icon(
            onPressed: () => setState(() => _showOthers = !_showOthers),
            icon: Icon(
              _showOthers
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
            ),
            label: const Text('Outras categorias'),
          ),
          if (_showOthers)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final category in widget.others) _chip(category)],
            ),
        ],
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              widget.errorText!,
              style: text.labelMedium!.copyWith(color: c.danger),
            ),
          ),
      ],
    );
  }
}
