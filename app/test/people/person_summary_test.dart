import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/application/people_providers.dart';
import 'package:vilanance/people/application/person_summary.dart';

final october = YearMonth(2026, 10);

PersonEntry item(
  String id, {
  required int amount,
  required int share,
  required DateTime date,
  TransactionType type = TransactionType.purchase,
  YearMonth? competence,
  (int, int)? installment,
}) => PersonEntry(
  TransactionRow(
    id: id,
    accountId: 'conta',
    origin: TransactionOrigin.manual,
    purchaseDate: date,
    competence: competence ?? YearMonth.of(date),
    cleanDescription: id,
    amountCents: amount,
    type: type,
    installmentNumber: installment?.$1,
    installmentTotal: installment?.$2,
    recordStatus: RecordStatus.confirmed,
    ownTransfer: false,
    includedInBatch: true,
    duplicateFlag: DedupFlag.none,
    pairDeclined: false,
    othersCents: share,
    sharesOneOff: false,
    createdAt: date,
  ),
  share,
);

PersonCharge charge(List<PersonEntry> entries) => chargeOf(
  name: 'Ana',
  entries: entries,
  currentMonth: october,
  categoryNames: const [],
);

final purchase = item(
  'Loja',
  amount: -9000,
  share: -3000,
  date: DateTime.utc(2026, 9, 10),
);
final refund = item(
  'Loja',
  amount: 1500,
  share: 500,
  date: DateTime.utc(2026, 9, 12),
  type: TransactionType.refund,
);
final payment = item(
  'Pix de Ana Souza',
  amount: 1000,
  share: 1000,
  date: DateTime.utc(2026, 10, 2),
  type: TransactionType.income,
);
final installment = item(
  'Sofá',
  amount: -8000,
  share: -8000,
  date: DateTime.utc(2026, 8, 1),
  competence: october,
  installment: (3, 4),
);
final future = item(
  'Sofá',
  amount: -8000,
  share: -8000,
  date: DateTime.utc(2026, 8, 1),
  competence: YearMonth(2026, 11),
  installment: (4, 4),
);

void main() {
  setUpAll(initDateFormats);

  test('R19.9 as linhas somam o valor cobrado, e as futuras ficam à parte', () {
    final entries = [future, payment, installment, refund, purchase];
    final result = charge(entries);
    final balance = balancesByPerson([
      for (final e in entries)
        ShareEntry(
          LedgerEntry(
            id: e.entry.id,
            accountId: e.entry.accountId,
            competence: e.entry.competence,
            purchaseDate: e.entry.purchaseDate,
            amountCents: e.entry.amountCents,
            type: e.entry.type,
            origin: e.entry.origin,
            recordStatus: e.entry.recordStatus,
          ),
          [PersonShare('ana', e.shareCents)],
        ),
    ], currentMonth: october)['ana']!;

    expect(result.items.map((i) => i.owedCents), [3000, -500, 8000, -1000]);
    expect(result.dueCents, balance.dueCents);
    expect(result.futureCents, balance.futureCents);
  });

  test('R19.9 cada tipo tem o seu rótulo', () {
    final result = charge([payment, installment, refund, purchase]);

    expect(result.items.map((i) => i.label), [
      'Loja',
      'Estorno de Loja',
      'Sofá (3/4)',
      'Pagamento',
    ]);
  });

  test('R19.9 a ordem de entrada não muda o resultado', () {
    final entries = [payment, installment, refund, purchase];

    expect(
      chargeText(charge(entries)),
      chargeText(charge([...entries.reversed])),
    );
  });
}
