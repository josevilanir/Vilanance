import 'dart:math';

import '../calendar/year_month.dart';
import 'month_summary.dart';

const firstProjectionDay = 3;

List<int> dailyCumulativeSpend(
  YearMonth month,
  Iterable<LedgerEntry> entries, {
  required DateTime today,
}) {
  final byDay = List.filled(_elapsedDays(month, today), 0);
  for (final e in entries) {
    if (e.competence != month || sideOf(e) != LedgerSide.expense) continue;
    final index = min(e.purchaseDate.day, month.lastDay.day) - 1;
    if (index < byDay.length) byDay[index] -= e.ownCents;
  }
  var total = 0;
  return [for (final cents in byDay) total += cents];
}

int? projectMonthEnd(
  YearMonth month,
  Iterable<LedgerEntry> entries, {
  required DateTime today,
}) {
  if (month != YearMonth.of(today) || today.day < firstProjectionDay) {
    return null;
  }
  final spentSoFar = dailyCumulativeSpend(month, entries, today: today).last;
  if (spentSoFar <= 0) return null;
  final projected =
      (2 * spentSoFar * month.lastDay.day + today.day) ~/ (2 * today.day);
  return max(projected, summarizeMonth(month, entries).spentCents);
}

({int day, int cents})? paceDifference(List<int> current, List<int> previous) {
  final day = min(current.length, previous.length);
  if (day == 0) return null;
  return (day: day, cents: current[day - 1] - previous[day - 1]);
}

int _elapsedDays(YearMonth month, DateTime today) {
  final current = YearMonth.of(today);
  if (month.isBefore(current)) return month.lastDay.day;
  return month == current ? today.day : 0;
}
