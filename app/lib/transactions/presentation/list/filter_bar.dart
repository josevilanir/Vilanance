import 'dart:math';

import 'package:flutter/material.dart';

import 'filter_chips.dart';
import 'search_field.dart';

/// T03: busca e chips de filtro, no topo da lista.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key});

  @override
  Widget build(BuildContext context) =>
      const Column(children: [SearchField(), FilterChips()]);
}

/// A [FilterBar] sobre a lista. Os chips quebram a linha, então a altura da
/// barra varia: com fonte grande ou teclado aberto, ela para na metade da tela
/// e rola sozinha, e a lista nunca some.
class FilteredListLayout extends StatelessWidget {
  const FilteredListLayout({required this.list, super.key});

  final Widget list;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                max(0, box.maxHeight - MediaQuery.paddingOf(context).bottom) /
                2,
          ),
          child: const SingleChildScrollView(child: FilterBar()),
        ),
        const SizedBox(height: 8),
        Expanded(child: list),
      ],
    ),
  );
}
