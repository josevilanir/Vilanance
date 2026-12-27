import '../calendar/year_month.dart';
import 'month_summary.dart';

int investedBalance(Iterable<LedgerEntry> entries, YearMonth upTo) => entries
    .where(
      (e) => !e.competence.isAfter(upTo) && sideOf(e) == LedgerSide.investment,
    )
    .fold(0, (sum, e) => sum - e.ownCents);

double? goalProgress(int netCents, int? goalCents) {
  if (goalCents == null || goalCents <= 0) return null;
  return (netCents / goalCents).clamp(0, 1).toDouble();
}
