import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shell/routes.dart';
import '../../theme/category_color.dart';
import '../application/home_providers.dart';
import 'category_spend_row.dart';
import 'home_card.dart';

class CategoryBreakdown extends StatelessWidget {
  const CategoryBreakdown({
    required this.data,
    required this.discreet,
    super.key,
  });

  static const _limit = 5;
  static const _barHeight = 12.0;

  final HomeData data;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final entries =
        data.summary.spentByCategory.entries.where((e) => e.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isEmpty) return const SizedBox.shrink();
    final total = entries.fold(0, (sum, e) => sum + e.value);
    final top = categoryShares(
      data.summary.spentByCategory,
      top: _limit,
    ).whereType<SingleCategoryShare>();

    return HomeCard(
      key: const Key('category-breakdown'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeCardTitle(
            'Por categoria',
            action: entries.length > _limit
                ? TextButton(
                    onPressed: () =>
                        context.push(Routes.analysisOf(LedgerSide.expense)),
                    child: const Text('Ver todas'),
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_barHeight / 2),
              child: SizedBox(
                height: _barHeight,
                child: Row(
                  children: [
                    for (final (i, e) in entries.indexed)
                      Expanded(
                        flex: e.value,
                        child: Container(
                          margin: EdgeInsets.only(
                            right: i == entries.length - 1 ? 0 : 2,
                          ),
                          color: categoryColor(
                            data.categories[e.key]?.colorHue,
                            brightness,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          for (final share in top)
            CategorySpendRow(
              category: data.categories[share.categoryId],
              percent: (share.cents * 100 / total).round(),
              value: formatBrl(share.cents, discreet: discreet),
              onTap: () => context.push(
                Routes.analysisOf(
                  LedgerSide.expense,
                  selected: (categoryId: share.categoryId),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
