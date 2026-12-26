import 'dart:math';

import 'package:meta/meta.dart';

import '../calendar/year_month.dart';
import '../summary/month_summary.dart';
import '../transactions/transaction_enums.dart';

/// R19.1: a parte de uma pessoa, com o sinal do lançamento.
@immutable
class PersonShare {
  const PersonShare(this.personId, this.amountCents);

  final String personId;
  final int amountCents;

  @override
  bool operator ==(Object other) =>
      other is PersonShare &&
      other.personId == personId &&
      other.amountCents == amountCents;

  @override
  int get hashCode => Object.hash(personId, amountCents);

  @override
  String toString() => 'PersonShare($personId, $amountCents)';
}

@immutable
class ShareEntry {
  const ShareEntry(this.entry, this.shares);

  final LedgerEntry entry;
  final List<PersonShare> shares;
}

/// R19.1.
List<PersonShare> splitEqually(int amountCents, List<String> personIds) {
  final people = personIds.toSet().toList();
  final each = amountCents.abs() ~/ (people.length + 1);
  if (each == 0) return const [];
  final signed = amountCents.isNegative ? -each : each;
  return [for (final id in people) PersonShare(id, signed)];
}

/// R19.1. Quem grava confere também o tipo do lançamento (R19.3, R19.4).
bool isValidSplit(int amountCents, List<PersonShare> shares) {
  final sign = amountCents.sign;
  final seen = <String>{};
  var total = 0;
  for (final s in shares) {
    if (s.amountCents == 0 || s.amountCents.sign != sign) return false;
    if (!seen.add(s.personId)) return false;
    total += s.amountCents.abs();
  }
  return total <= amountCents.abs();
}

/// R19.6, R19.7.
List<PersonShare> rescaleShares(
  List<PersonShare> shares, {
  required int fromCents,
  required int toCents,
}) {
  if (fromCents == 0 || toCents == 0) return const [];
  final fromMagnitude = fromCents.abs();
  final toMagnitude = toCents.abs();
  final scaled = [
    for (final s in shares)
      (s.amountCents.abs() * toMagnitude) ~/ fromMagnitude,
  ];
  final remainders = [
    for (final s in shares) (s.amountCents.abs() * toMagnitude) % fromMagnitude,
  ];
  final wholeSum = shares.fold<int>(0, (t, s) => t + s.amountCents.abs());
  if (wholeSum == fromMagnitude) {
    _giveLeftover(scaled, remainders, toMagnitude - _sum(scaled));
  }
  final sign = toCents.sign;
  return [
    for (var i = 0; i < shares.length; i++)
      if (scaled[i] > 0) PersonShare(shares[i].personId, sign * scaled[i]),
  ];
}

/// R19.5: a parcela seguinte repete as partes da anterior, no valor dela.
List<PersonShare> shareForAmount(
  List<PersonShare> shares, {
  required int fromCents,
  required int toCents,
}) => fromCents == toCents
    ? shares
    : rescaleShares(shares, fromCents: fromCents, toCents: toCents);

/// R19.8: as mesmas pessoas com os mesmos valores, em qualquer ordem.
bool sameShares(List<PersonShare> a, List<PersonShare> b) {
  final left = {for (final s in a) s.personId: s.amountCents};
  final right = {for (final s in b) s.personId: s.amountCents};
  return left.length == right.length &&
      left.entries.every((e) => right[e.key] == e.value);
}

/// R19.1, R9.7: as partes de cada parcela; cada pessoa soma o total dela.
List<List<PersonShare>> splitSharesAcross(
  List<PersonShare> shares,
  List<int> partsCents,
) {
  var remaining = _sum(partsCents);
  if (!isValidSplit(remaining, shares)) {
    return [for (final _ in partsCents) const <PersonShare>[]];
  }
  var left = shares;
  final perPart = <List<PersonShare>>[];
  for (final part in partsCents) {
    final mine = rescaleShares(left, fromCents: remaining, toCents: part);
    perPart.add(mine);
    left = _subtract(left, mine);
    remaining -= part;
  }
  return perPart;
}

List<PersonShare> _subtract(List<PersonShare> from, List<PersonShare> taken) {
  final takenBy = {for (final s in taken) s.personId: s.amountCents};
  return [
    for (final s in from)
      if (s.amountCents - (takenBy[s.personId] ?? 0) != 0)
        PersonShare(s.personId, s.amountCents - (takenBy[s.personId] ?? 0)),
  ];
}

void _giveLeftover(List<int> scaled, List<int> remainders, int leftover) {
  final order = List.generate(scaled.length, (i) => i)
    ..sort((a, b) {
      final byRemainder = remainders[b].compareTo(remainders[a]);
      return byRemainder != 0 ? byRemainder : a.compareTo(b);
    });
  for (final i in order.take(leftover)) {
    scaled[i] += 1;
  }
}

int _sum(Iterable<int> values) => values.fold(0, (t, v) => t + v);

/// R19.6: parcelas absorvidas (R11.5).
List<PersonShare> mergeShares(Iterable<List<PersonShare>> lists) {
  final totals = <String, int>{};
  for (final list in lists) {
    for (final s in list) {
      totals.update(
        s.personId,
        (v) => v + s.amountCents,
        ifAbsent: () => s.amountCents,
      );
    }
  }
  return [
    for (final e in totals.entries)
      if (e.value != 0) PersonShare(e.key, e.value),
  ];
}

/// R19.3, R19.4: negativo é crédito da pessoa.
Map<String, int> owedByPerson(Iterable<ShareEntry> entries) {
  final owed = <String, int>{};
  for (final e in entries) {
    if (sideOf(e.entry) == LedgerSide.excluded) continue;
    for (final s in e.shares) {
      owed.update(
        s.personId,
        (v) => v - s.amountCents,
        ifAbsent: () => -s.amountCents,
      );
    }
  }
  return owed;
}

@immutable
class PersonBalance {
  const PersonBalance({required this.dueCents, required this.futureCents});

  static const zero = PersonBalance(dueCents: 0, futureCents: 0);

  final int dueCents;
  final int futureCents;

  int get totalCents => dueCents + futureCents;

  bool get hasDebt => dueCents > 0 || futureCents > 0;

  bool get isSettled => dueCents == 0 && futureCents == 0;

  @override
  bool operator ==(Object other) =>
      other is PersonBalance &&
      other.dueCents == dueCents &&
      other.futureCents == futureCents;

  @override
  int get hashCode => Object.hash(dueCents, futureCents);

  @override
  String toString() => 'PersonBalance($dueCents, $futureCents)';
}

Map<String, PersonBalance> balancesByPerson(
  Iterable<ShareEntry> entries, {
  required YearMonth currentMonth,
}) {
  final due = owedByPerson(
    entries.where((e) => !e.entry.competence.isAfter(currentMonth)),
  );
  final future = owedByPerson(
    entries.where((e) => e.entry.competence.isAfter(currentMonth)),
  );
  return {
    for (final id in {...due.keys, ...future.keys})
      id: PersonBalance(dueCents: due[id] ?? 0, futureCents: future[id] ?? 0),
  };
}

List<T> sinceLastSettled<T>(
  List<T> oldestFirst,
  int Function(T item) owedCents,
) {
  var balance = 0;
  var start = 0;
  for (final (index, item) in oldestFirst.indexed) {
    balance += owedCents(item);
    if (balance == 0) start = index + 1;
  }
  return oldestFirst.sublist(start);
}

/// R19.8: a nova parte da pessoa em cada lançamento que muda.
Map<String, int> waiveBalance(String personId, Iterable<ShareEntry> entries) {
  final counted = [
    for (final e in entries)
      if (sideOf(e.entry) != LedgerSide.excluded) e,
  ];
  var remaining = owedByPerson(counted)[personId] ?? 0;
  if (remaining <= 0) return const {};
  final purchases = [
    for (final e in counted)
      if (_shareOf(personId, e.shares) case final share when share < 0)
        (e.entry, share),
  ]..sort(_newestFirst);
  final refunded = _refundedByPurchase(personId, counted, purchases);
  final result = <String, int>{};
  for (final (entry, share) in purchases) {
    final cut = min(remaining, -share - (refunded[entry.id] ?? 0));
    if (cut == 0) continue;
    result[entry.id] = share + cut;
    remaining -= cut;
  }
  return result;
}

/// R19.7: quanto de cada compra da pessoa já voltou em estorno do mesmo
/// estabelecimento. Estorno sem compra conhecida conta como pagamento.
Map<String, int> _refundedByPurchase(
  String personId,
  List<ShareEntry> counted,
  List<(LedgerEntry, int)> purchases,
) {
  final refunded = <String, int>{};
  for (final refund in counted) {
    if (refund.entry.type != TransactionType.refund) continue;
    var left = max(0, _shareOf(personId, refund.shares));
    for (final (entry, share) in purchases) {
      if (entry.accountId != refund.entry.accountId ||
          entry.merchant != refund.entry.merchant ||
          entry.purchaseDate.isAfter(refund.entry.purchaseDate)) {
        continue;
      }
      final used = min(left, -share - (refunded[entry.id] ?? 0));
      refunded[entry.id] = (refunded[entry.id] ?? 0) + used;
      left -= used;
    }
  }
  return refunded;
}

int _shareOf(String personId, List<PersonShare> shares) =>
    _sum(shares.where((s) => s.personId == personId).map((s) => s.amountCents));

int _newestFirst((LedgerEntry, int) a, (LedgerEntry, int) b) {
  final byMonth = b.$1.competence.compareTo(a.$1.competence);
  if (byMonth != 0) return byMonth;
  final byDate = b.$1.purchaseDate.compareTo(a.$1.purchaseDate);
  return byDate != 0 ? byDate : b.$1.id.compareTo(a.$1.id);
}
