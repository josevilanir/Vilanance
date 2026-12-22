import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../theme/category_color.dart';
import '../../theme/tokens.dart';
import '../application/categories_service.dart';

/// Cores que a pessoa pode escolher: as matizes do protótipo e o cinza
/// neutro (nula).
const categoryHues = <int?>[
  null,
  0,
  30,
  50,
  75,
  105,
  125,
  150,
  165,
  190,
  210,
  230,
  265,
  300,
  330,
  350,
];

/// T09: criar (na aba aberta) ou editar nome e cor; arquivar.
Future<void> showCategoryForm(
  BuildContext context, {
  CategoryRow? category,
  CategoryNature nature = CategoryNature.expense,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => CategoryFormSheet(category: category, nature: nature),
);

class CategoryFormSheet extends ConsumerStatefulWidget {
  const CategoryFormSheet({required this.nature, super.key, this.category});

  /// Nula = nova categoria de [nature].
  final CategoryRow? category;
  final CategoryNature nature;

  @override
  ConsumerState<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<CategoryFormSheet> {
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late int? _hue = widget.category?.colorHue;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(CategoriesService) action) async {
    try {
      await action(ref.read(categoriesServiceProvider));
      if (mounted) Navigator.pop(context);
    } on CategoryRejected catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _save() => _run((s) async {
    final category = widget.category;
    if (category == null) {
      await s.create(name: _name.text, nature: widget.nature, colorHue: _hue);
    } else {
      await s.update(category.id, name: _name.text, colorHue: _hue);
    }
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final category = widget.category;
    final archivable =
        category != null && (category.systemKey?.canBeArchived ?? true);
    final error = _error;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              category == null ? 'Nova categoria' : 'Editar categoria',
              style: text.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('categoria-nome'),
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nome'),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final hue in categoryHues)
                  IconButton(
                    tooltip: hue == null ? 'Cinza' : 'Cor $hue',
                    isSelected: hue == _hue,
                    onPressed: () => setState(() => _hue = hue),
                    icon: _ColorSwatch(hue: hue),
                    selectedIcon: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: context.colors.text,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: _ColorSwatch(hue: hue),
                    ),
                  ),
              ],
            ),
            if (error != null)
              Text(
                error,
                style: text.bodySmall!.copyWith(color: context.colors.danger),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Salvar')),
            if (archivable)
              TextButton(
                onPressed: () => _run((s) => s.archive(category.id)),
                child: const Text('Arquivar'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.hue});

  static const _size = 10.0;

  final int? hue;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _size,
    child: ColoredBox(color: categoryColor(hue, Theme.of(context).brightness)),
  );
}
