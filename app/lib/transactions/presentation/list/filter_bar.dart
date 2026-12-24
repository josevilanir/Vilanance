import 'dart:math';

import 'package:flutter/material.dart';

import 'account_filter_row.dart';
import 'advanced_filters_button.dart';
import 'category_filter_row.dart';
import 'kind_segments.dart';
import 'result_strip.dart';
import 'search_field.dart';

const _minListHeight = 160.0;

class FilterBar extends StatelessWidget {
  const FilterBar({this.header, super.key});

  final Widget? header;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (header != null) Center(child: header),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Row(
          spacing: 8,
          children: [
            Expanded(child: SearchField()),
            AdvancedFiltersButton(),
          ],
        ),
      ),
      const KindSegments(),
      const SizedBox(height: 8),
      const CategoryFilterRow(),
      const AccountFilterRow(),
      const ResultStrip(),
    ],
  );
}

class FilteredListLayout extends StatefulWidget {
  const FilteredListLayout({required this.list, this.header, super.key});

  final Widget list;
  final Widget? header;

  @override
  State<FilteredListLayout> createState() => _FilteredListLayoutState();
}

class _FilteredListLayoutState extends State<FilteredListLayout> {
  final _filters = ScrollController();

  @override
  void dispose() {
    _filters.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final available = max(
        0.0,
        box.maxHeight - MediaQuery.paddingOf(context).bottom,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: max(available / 2, available - _minListHeight),
            ),
            child: Scrollbar(
              controller: _filters,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _filters,
                child: FilterBar(header: widget.header),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: widget.list),
        ],
      );
    },
  );
}
