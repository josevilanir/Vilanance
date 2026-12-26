import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';
import '../application/owner_choice.dart';

const _unknownName = 'outra pessoa';
const _namedInRow = 2;

String ownerText(
  OwnerChoice choice, {
  required int amountCents,
  required Iterable<PersonRow> people,
  bool isIncome = false,
  bool discreet = false,
}) {
  final names = {for (final p in people) p.id: p.name};
  String nameOf(String id) => names[id] ?? _unknownName;
  final none = isIncome ? 'De ninguém' : 'Sua';
  switch (choice) {
    case OwnerMine():
      return none;
    case OwnerWhole(:final personId):
      return 'De ${nameOf(personId)}';
    case OwnerEqualSplit() || OwnerCustom():
      final shares = choice.sharesFor(amountCents);
      final ids = amountCents == 0
          ? choice.personIds
          : [for (final s in shares) s.personId];
      if (ids.isEmpty) return none;
      if (ids.length > 1) return 'Dividida com ${ids.length} pessoas';
      final name = nameOf(ids.single);
      if (amountCents == 0) return 'Dividida com $name';
      final share = shares.single.amountCents;
      if (share == amountCents) return 'De $name';
      final value = formatBrl(share.abs(), discreet: discreet);
      return share < 0 ? '$name deve $value' : 'Abate $value de $name';
  }
}

String sharedWithText(
  List<PersonShare> shares, {
  required int amountCents,
  required Iterable<PersonRow> people,
}) {
  final choice = OwnerChoice.fromShares(shares, amountCents);
  final ids = choice.personIds;
  if (choice is OwnerWhole || ids.length > _namedInRow) {
    return ownerText(choice, amountCents: amountCents, people: people);
  }
  final names = {for (final p in people) p.id: p.name};
  final named = ids.map((id) => names[id] ?? _unknownName).join(' e ');
  return 'Dividida com $named';
}
