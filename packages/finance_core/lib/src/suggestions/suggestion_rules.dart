import 'package:meta/meta.dart';

import '../accounts/account_kind.dart';
import '../calendar/calendar_date.dart';
import '../installments/installment.dart';
import '../reconciliation/reconcile.dart';

const repeatedNoticeWindow = Duration(minutes: 5);

@immutable
class NoticeStamp {
  const NoticeStamp({
    required this.noticeKey,
    required this.package,
    required this.fingerprint,
    required this.postedAt,
  });

  final String noticeKey;
  final String package;
  final String fingerprint;
  final DateTime postedAt;
}

bool isRepeatedNotice(NoticeStamp notice, Iterable<NoticeStamp> known) =>
    known.any(
      (other) =>
          other.noticeKey == notice.noticeKey ||
          (other.package == notice.package &&
              other.fingerprint == notice.fingerprint &&
              other.postedAt.difference(notice.postedAt).abs() <=
                  repeatedNoticeWindow),
    );

enum NoticeAccountType { card, checking, open }

@immutable
class SuggestionAccount {
  const SuggestionAccount({
    required this.id,
    required this.kind,
    required this.institution,
    this.archived = false,
  });

  final String id;
  final AccountKind kind;
  final Institution institution;
  final bool archived;
}

String? suggestionAccountId({
  required Institution institution,
  required NoticeAccountType type,
  required Iterable<SuggestionAccount> accounts,
}) {
  final candidates = accounts.where(
    (a) => !a.archived && a.institution == institution && _serves(a.kind, type),
  );
  return candidates.length == 1 ? candidates.single.id : null;
}

bool _serves(AccountKind kind, NoticeAccountType type) => switch (type) {
  NoticeAccountType.card => kind == AccountKind.creditCard,
  NoticeAccountType.checking => kind == AccountKind.checking,
  NoticeAccountType.open => kind.isImportable,
};

@immutable
class SuggestedPurchase {
  const SuggestedPurchase({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amountCents,
    this.installments = 1,
  });

  final String id;
  final String? accountId;
  final DateTime date;

  final int amountCents;
  final int installments;
}

@immutable
class LaunchedEntry {
  const LaunchedEntry({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amountCents,
    this.installment,
    this.reconciledWithId,
  });

  final String id;
  final String accountId;
  final DateTime date;
  final int amountCents;
  final Installment? installment;
  final String? reconciledWithId;

  String get _launchId => reconciledWithId ?? id;
}

typedef _Match = ({
  SuggestedPurchase suggestion,
  LaunchedEntry entry,
  int days,
});

Set<String> alreadyLaunched(
  Iterable<SuggestedPurchase> suggestions,
  Iterable<LaunchedEntry> entries,
) {
  final matches = <_Match>[
    for (final suggestion in suggestions)
      for (final entry in entries)
        if (_looksTheSame(suggestion, entry))
          (
            suggestion: suggestion,
            entry: entry,
            days: suggestion.date.daysApart(entry.date),
          ),
  ]..sort(_byProximity);
  final marked = <String>{};
  final claimed = <String>{};
  for (final match in matches) {
    final suggestionId = match.suggestion.id;
    final launchId = match.entry._launchId;
    if (marked.contains(suggestionId) || claimed.contains(launchId)) continue;
    marked.add(suggestionId);
    claimed.add(launchId);
  }
  return marked;
}

int _byProximity(_Match a, _Match b) {
  final byDays = a.days.compareTo(b.days);
  if (byDays != 0) return byDays;
  final byDate = a.suggestion.date.compareTo(b.suggestion.date);
  if (byDate != 0) return byDate;
  final bySuggestion = a.suggestion.id.compareTo(b.suggestion.id);
  if (bySuggestion != 0) return bySuggestion;
  return a.entry.id.compareTo(b.entry.id);
}

bool _looksTheSame(SuggestedPurchase suggestion, LaunchedEntry entry) =>
    suggestion.accountId == entry.accountId &&
    suggestion.date.daysApart(entry.date) <= maxSuggestedDayDifference &&
    _sameValue(suggestion, entry);

bool _sameValue(SuggestedPurchase suggestion, LaunchedEntry entry) {
  final spent = -entry.amountCents;
  final installment = entry.installment;
  if (installment == null) return spent == suggestion.amountCents;
  final sameCount =
      suggestion.installments == 1 ||
      suggestion.installments == installment.total;
  return installment.isFirst &&
      sameCount &&
      _withinRounding(
        spent * installment.total,
        suggestion.amountCents,
        installment.total,
      );
}

bool _withinRounding(int launchedCents, int suggestedCents, int installments) {
  final largestRemainder = installments - 1;
  return (launchedCents - suggestedCents).abs() <=
      largestRemainder * largestRemainder;
}

enum StatementCheck { leaves, warns, clear }

StatementCheck statementCheck({
  required String? accountId,
  required DateTime date,
  required Map<String, DateTime> coveredUntilByAccount,
}) {
  final coveredUntil = coveredUntilByAccount[accountId];
  if (coveredUntil == null) return StatementCheck.clear;
  final daysBeforeEnd = coveredUntil.dateOnly.difference(date.dateOnly).inDays;
  if (daysBeforeEnd > maxSuggestedDayDifference) return StatementCheck.leaves;
  return daysBeforeEnd < 0 ? StatementCheck.clear : StatementCheck.warns;
}

bool isHeldByOpenBatch({
  required String? accountId,
  required DateTime date,
  required Map<String, DateTime> openPeriodEndByAccount,
}) {
  final end = openPeriodEndByAccount[accountId];
  return end != null && !date.dateOnly.isAfter(end.dateOnly);
}
