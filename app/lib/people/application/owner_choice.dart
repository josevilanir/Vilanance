import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart' show immutable, setEquals;

@immutable
sealed class OwnerChoice {
  const OwnerChoice();

  factory OwnerChoice.fromShares(List<PersonShare> shares, int amountCents) {
    if (shares.isEmpty) return const OwnerMine();
    final ids = [for (final s in shares) s.personId];
    if (shares.length == 1 && shares.single.amountCents == amountCents) {
      return OwnerWhole(ids.single);
    }
    if (sameShares(shares, splitEqually(amountCents, ids))) {
      return OwnerEqualSplit(ids);
    }
    return OwnerCustom(shares, totalCents: amountCents);
  }

  List<String> get personIds;

  List<PersonShare> sharesFor(int amountCents);
}

final class OwnerMine extends OwnerChoice {
  const OwnerMine();

  @override
  List<String> get personIds => const [];

  @override
  List<PersonShare> sharesFor(int amountCents) => const [];

  @override
  bool operator ==(Object other) => other is OwnerMine;

  @override
  int get hashCode => (OwnerMine).hashCode;
}

final class OwnerWhole extends OwnerChoice {
  const OwnerWhole(this.personId);

  final String personId;

  @override
  List<String> get personIds => [personId];

  @override
  List<PersonShare> sharesFor(int amountCents) =>
      amountCents == 0 ? const [] : [PersonShare(personId, amountCents)];

  @override
  bool operator ==(Object other) =>
      other is OwnerWhole && other.personId == personId;

  @override
  int get hashCode => personId.hashCode;
}

final class OwnerEqualSplit extends OwnerChoice {
  OwnerEqualSplit(List<String> personIds)
    : personIds = List.unmodifiable(personIds);

  @override
  final List<String> personIds;

  @override
  List<PersonShare> sharesFor(int amountCents) =>
      splitEqually(amountCents, personIds);

  @override
  bool operator ==(Object other) =>
      other is OwnerEqualSplit &&
      other.personIds.length == personIds.length &&
      setEquals(other.personIds.toSet(), personIds.toSet());

  @override
  int get hashCode => Object.hashAllUnordered(personIds);
}

final class OwnerCustom extends OwnerChoice {
  OwnerCustom(List<PersonShare> shares, {required this.totalCents})
    : shares = List.unmodifiable(shares);

  final List<PersonShare> shares;
  final int totalCents;

  @override
  List<String> get personIds => [for (final s in shares) s.personId];

  @override
  List<PersonShare> sharesFor(int amountCents) =>
      rescaleShares(shares, fromCents: totalCents, toCents: amountCents);

  @override
  bool operator ==(Object other) =>
      other is OwnerCustom &&
      other.totalCents == totalCents &&
      sameShares(other.shares, shares);

  @override
  int get hashCode => Object.hash(totalCents, Object.hashAllUnordered(shares));
}
