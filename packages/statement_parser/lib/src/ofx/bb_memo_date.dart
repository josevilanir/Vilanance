import '../text/dates.dart';

const _maxDaysBeforePosting = 7;

final _memoDayMonth = RegExp(r'^\s*(\d{2})/(\d{2})(?![\d/])');

/// R4.11.
DateTime bbPurchaseDate(String? memo, DateTime posted) {
  final match = memo == null ? null : _memoDayMonth.firstMatch(memo);
  if (match == null) return posted;
  final day = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  for (final year in [posted.year, posted.year - 1]) {
    final candidate = strictDate(year, month, day);
    if (candidate == null) continue;
    final daysBefore = posted.difference(candidate).inDays;
    if (daysBefore >= 0 && daysBefore <= _maxDaysBeforePosting) {
      return candidate;
    }
  }
  return posted;
}
