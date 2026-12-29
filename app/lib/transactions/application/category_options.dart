import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';
import '../data/transactions_repository.dart';
import 'transaction_filter.dart';

bool fitsSegment(CategoryRow category, KindSegment segment) =>
    switch (segment) {
      KindSegment.all || KindSegment.review => true,
      KindSegment.expense =>
        category.nature == CategoryNature.expense &&
            !isInvestmentCategory(category.id),
      KindSegment.income =>
        category.nature == CategoryNature.income &&
            !isInvestmentCategory(category.id),
    };

List<CategoryRow> categoryOptions(
  List<CategoryRow> categories,
  KindSegment segment,
  Set<String?> selected,
) {
  bool isOffered(CategoryRow c) => !c.archived && fitsSegment(c, segment);
  return [
    for (final c in categories)
      if (selected.contains(c.id) && !isOffered(c)) c,
    for (final c in categories)
      if (isOffered(c)) c,
  ];
}

Set<String?> keepFitting(
  Set<String?> selected,
  List<CategoryRow> categories,
  KindSegment segment,
) => selected.difference({
  for (final c in categories)
    if (!fitsSegment(c, segment)) c.id,
});
