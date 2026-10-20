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
