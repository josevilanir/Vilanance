import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/application/categories_provider.dart';
import '../../../database/app_database.dart';
import '../../application/category_options.dart';
import '../../application/transactions_list_providers.dart';
import 'category_filter_tile.dart';

const _tileWidth = 80.0;

class CategoryFilterRow extends ConsumerStatefulWidget {
  const CategoryFilterRow({super.key});

  @override
  ConsumerState<CategoryFilterRow> createState() => _CategoryFilterRowState();
}

class _CategoryFilterRowState extends ConsumerState<CategoryFilterRow> {
  final _scroll = ScrollController();
  final _keys = <String?, GlobalKey>{};
  var _isTapping = false;
  var _shouldReveal = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _tap(VoidCallback change) {
    _isTapping = true;
    change();
    _isTapping = false;
  }

  void _reveal(Iterable<String?> ordered) {
    if (ordered.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = _keys[ordered.first]?.currentContext?.findRenderObject();
      if (target == null) return;
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        _scroll.position.ensureVisible(target, alignmentPolicy: policy);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(transactionFilterProvider, (previous, next) {
      final isSameRow =
          previous?.segment == next.segment &&
          setEquals(previous?.categoryIds, next.categoryIds);
      if (_isTapping || isSameRow) return;
      _shouldReveal = next.categoryIds.isNotEmpty;
    });
    final filter = ref.watch(transactionFilterProvider);
    final selected = filter.categoryIds;
    final set = ref.read(transactionFilterProvider.notifier);
    final all = ref.watch(allCategoriesProvider).value;
    final options = categoryOptions(
      all ?? const <CategoryRow>[],
      filter.segment,
      selected,
    );
    if (_shouldReveal && all != null) {
      _shouldReveal = false;
      _reveal([
        for (final c in options)
          if (selected.contains(c.id)) c.id,
        if (selected.contains(null)) null,
      ]);
    }
    final width =
        _tileWidth * max(1.0, MediaQuery.textScalerOf(context).scale(1));

    Widget tile(String? id, String label, CategoryRow? category) =>
        CategoryFilterTile(
          key: _keys.putIfAbsent(id, GlobalKey.new),
          label: label,
          icon: category?.icon,
          hue: category?.colorHue,
          width: width,
          isSelected: selected.contains(id),
          onTap: () => _tap(() => set.toggleCategory(id)),
        );

    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryFilterTile.all(
            width: width,
            isSelected: selected.isEmpty,
            onTap: () => _tap(() => set.setCategories(const {})),
          ),
          for (final c in options) tile(c.id, c.name, c),
          tile(null, 'Sem categoria', null),
        ],
      ),
    );
  }
}
