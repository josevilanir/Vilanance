import 'dart:math';

import 'package:flutter/material.dart';

import 'filter_chips.dart';
import 'search_field.dart';

/// T03: busca e chips de filtro, no topo da lista.
class FilterBar extends StatelessWidget {
  const FilterBar({this.header, super.key});

  final Widget? header;

  @override
  Widget build(BuildContext context) =>
      Column(children: [?header, const SearchField(), const FilterChips()]);
}

/// A [FilterBar] sobre a lista. Os chips quebram a linha, então a altura da
/// barra varia: com fonte grande ou teclado aberto, ela para na metade da tela
/// e rola sozinha, e a lista nunca some.
class FilteredListLayout extends StatelessWidget {
  const FilteredListLayout({required this.list, this.header, super.key});

  final Widget list;
  final Widget? header;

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
          child: SingleChildScrollView(child: FilterBar(header: header)),
        ),
        const SizedBox(height: 8),
        Expanded(child: list),
      ],
    ),
  );
}
