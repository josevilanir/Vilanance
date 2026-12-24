import 'package:meta/meta.dart';

@immutable
sealed class CategoryShare {
  const CategoryShare(this.cents);

  final int cents;
}

final class SingleCategoryShare extends CategoryShare {
  const SingleCategoryShare(this.categoryId, super.cents);

  final String? categoryId;
}

final class RestShare extends CategoryShare {
  const RestShare(this.categoryIds, super.cents);

  final List<String?> categoryIds;
}

List<CategoryShare> categoryShares(
  Map<String?, int> centsByCategory, {
  int top = 6,
}) {
  final positive = centsByCategory.entries.where((e) => e.value > 0).toList()
    ..sort(_largestFirst);
  final rest = positive.skip(top).toList();
  return List.unmodifiable([
    for (final e in positive.take(top)) SingleCategoryShare(e.key, e.value),
    if (rest.isNotEmpty)
      RestShare(
        List.unmodifiable(rest.map((e) => e.key)),
        rest.fold(0, (sum, e) => sum + e.value),
      ),
  ]);
}

int _largestFirst(MapEntry<String?, int> a, MapEntry<String?, int> b) {
  final byValue = b.value.compareTo(a.value);
  if (byValue != 0) return byValue;
  final first = a.key;
  final second = b.key;
  if (first == null) return second == null ? 0 : 1;
  return second == null ? -1 : first.compareTo(second);
}
