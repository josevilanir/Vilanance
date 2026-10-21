import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/transactions/application/transaction_filter.dart';

final oct = YearMonth(2026, 10);

TransactionRow row(
  String id,
  int cents, {
  int day = 10,
  TransactionOrigin origin = TransactionOrigin.manual,
  ReconciliationStatus? status = ReconciliationStatus.awaiting,
  String description = 'Cinema',
  String? original,
  String account = 'cartao',
  String? category = 'lazer',
  TransactionType? type,
  bool ownTransfer = false,
}) => TransactionRow(
  id: id,
  accountId: account,
  origin: origin,
  purchaseDate: DateTime.utc(2026, 10, day),
  competence: oct,
  originalDescription: original,
  cleanDescription: description,
  amountCents: cents,
  type: type ?? (cents > 0 ? TransactionType.income : TransactionType.purchase),
  categoryId: category,
  ownTransfer: ownTransfer,
  recordStatus: RecordStatus.confirmed,
  includedInBatch: true,
  duplicateFlag: DedupFlag.none,
  pairDeclined: false,
  reconciliationStatus: origin == TransactionOrigin.manual ? status : null,
  createdAt: DateTime.utc(2026, 10, day),
);

List<String> ids(List<DayGroup> groups) => [
  for (final g in groups)
    for (final r in g.items) r.id,
];

void main() {
  final all = TransactionFilter(month: oct);

  test('agrupa por dia com o total que conta', () {
    final groups = filterAndGroup(
      [
        row('a', -3000, day: 12),
        row('b', 50000, day: 12, category: 'salario'),
        row('c', -1000, day: 12, ownTransfer: true),
        row('d', -2000, day: 10),
      ],
      all,
      pairedImportedIds: const {},
    );
    expect(groups.map((g) => g.day.day), [12, 10]);
    expect(groups.first.totalCents, 47000, reason: 'transferência não soma');
    expect(groups.last.totalCents, -2000);
  });

  test('R11.6 manual conciliado só aparece com o filtro "Conciliado"', () {
    final rows = [
      row('m', -8000, status: ReconciliationStatus.reconciled),
      row('i', -8000, origin: TransactionOrigin.imported),
      row('x', -500, origin: TransactionOrigin.imported),
    ];
    expect(ids(filterAndGroup(rows, all, pairedImportedIds: {'i'})), [
      'i',
      'x',
    ]);
    final reconciled = all.copyWith(
      reconciliation: () => ReconciliationFilter.reconciled,
    );
    expect(ids(filterAndGroup(rows, reconciled, pairedImportedIds: {'i'})), [
      'm',
      'i',
    ]);
    final notLaunched = all.copyWith(
      reconciliation: () => ReconciliationFilter.notLaunched,
    );
    expect(ids(filterAndGroup(rows, notLaunched, pairedImportedIds: {'i'})), [
      'x',
    ]);
  });

  test('busca na descrição limpa e na original, sem acento nem caixa', () {
    final rows = [
      row('a', -100, description: 'Padaria São João'),
      row(
        'b',
        -100,
        description: 'Uber',
        original: 'UBER *TRIP HELP.UBER.COM',
        origin: TransactionOrigin.imported,
      ),
      row('c', -100, description: 'Mercado'),
    ];
    List<String> search(String q) => ids(
      filterAndGroup(rows, all.copyWith(query: q), pairedImportedIds: const {}),
    );
    expect(search('sao joao'), ['a']);
    expect(search('trip'), ['b']);
    expect(search(''), hasLength(3));
  });

  test('filtros de conta, categoria, tipo, origem e estado', () {
    final rows = [
      row('a', -100, account: 'bb', category: 'mercado'),
      row('b', 900, category: 'salario'),
      row('c', -100, status: ReconciliationStatus.notFound),
      row('d', -100, origin: TransactionOrigin.imported),
    ];
    List<String> by(TransactionFilter f) =>
        ids(filterAndGroup(rows, f, pairedImportedIds: const {}));

    expect(by(all.copyWith(accountId: () => 'bb')), ['a']);
    expect(by(all.copyWith(categoryId: () => 'salario')), ['b']);
    expect(by(all.copyWith(kind: () => KindFilter.income)), ['b']);
    expect(by(all.copyWith(origin: () => TransactionOrigin.imported)), ['d']);
    expect(
      by(all.copyWith(reconciliation: () => ReconciliationFilter.notFound)),
      ['c'],
    );
    expect(
      by(
        all
            .copyWith(categoryId: () => 'salario')
            .copyWith(categoryId: () => null),
      ),
      hasLength(4),
      reason: 'limpar volta a todas',
    );
  });
}
