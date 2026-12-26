import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart' show immutable;

import '../../l10n/dates.dart';
import 'people_providers.dart';

@immutable
class ChargeItem {
  const ChargeItem({
    required this.date,
    required this.label,
    required this.owedCents,
  });

  final DateTime date;
  final String label;
  final int owedCents;
}

@immutable
class PersonCharge {
  const PersonCharge({
    required this.name,
    required this.items,
    required this.futureCents,
  });

  final String name;
  final List<ChargeItem> items;
  final int futureCents;

  int get dueCents => items.fold(0, (sum, item) => sum + item.owedCents);
}

PersonCharge chargeOf({
  required String name,
  required List<PersonEntry> entries,
  required YearMonth currentMonth,
  required List<String> categoryNames,
}) {
  bool isFuture(PersonEntry e) => e.entry.competence.isAfter(currentMonth);
  final due = [
    for (final e in [...entries]..sort(_oldestFirst))
      if (!isFuture(e)) _itemOf(e, categoryNames),
  ];
  return PersonCharge(
    name: name,
    items: sinceLastSettled(due, (item) => item.owedCents),
    futureCents: entries
        .where(isFuture)
        .fold(0, (sum, e) => sum - e.shareCents),
  );
}

String chargeText(PersonCharge charge) => [
  '${charge.name}, até este mês ficou ${formatBrl(charge.dueCents)}:',
  '',
  for (final item in charge.items)
    '${fullDate(item.date)} · ${item.label} · ${formatBrl(item.owedCents)}',
  if (charge.futureCents > 0) ...[
    '',
    'Ainda vem ${formatBrl(charge.futureCents)} em parcelas futuras, fora '
        'deste valor.',
  ],
].join('\n');

int _oldestFirst(PersonEntry a, PersonEntry b) {
  final byMonth = a.entry.competence.compareTo(b.entry.competence);
  if (byMonth != 0) return byMonth;
  final byDate = a.entry.purchaseDate.compareTo(b.entry.purchaseDate);
  if (byDate != 0) return byDate;
  final byKind = _rankInDay(a).compareTo(_rankInDay(b));
  return byKind != 0 ? byKind : a.entry.id.compareTo(b.entry.id);
}

bool _isRefund(PersonEntry item) => item.entry.type == TransactionType.refund;

bool _isPayment(PersonEntry item) =>
    item.entry.amountCents > 0 && !_isRefund(item);

int _rankInDay(PersonEntry item) =>
    _isPayment(item) ? 0 : (_isRefund(item) ? 2 : 1);

ChargeItem _itemOf(PersonEntry item, List<String> categoryNames) => ChargeItem(
  date: item.entry.purchaseDate,
  label: _labelOf(item, categoryNames),
  owedCents: -item.shareCents,
);

String _labelOf(PersonEntry item, List<String> categoryNames) {
  final row = item.entry;
  if (_isPayment(item)) return 'Pagamento';
  final installment = row.installmentNumber == null
      ? ''
      : ' (${row.installmentNumber}/${row.installmentTotal})';
  final description = shareableDescription(
    clean: row.cleanDescription,
    original: row.originalDescription,
    type: row.type,
    categoryNames: categoryNames,
  );
  final name = '$description$installment';
  return _isRefund(item) ? 'Estorno de $name' : name;
}
