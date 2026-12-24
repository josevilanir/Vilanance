import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

final oct = YearMonth(2026, 10);
final sep = YearMonth(2026, 9);

Budget fixed(String category, int cents) => Budget(
  id: 'teto-$category',
  categoryId: category,
  kind: BudgetKind.fixedAmount,
  amountCents: cents,
  validFrom: YearMonth(2026, 1),
);

LedgerEntry spend(
  String id,
  String category,
  int cents, {
  ReconciliationStatus? status = ReconciliationStatus.awaiting,
  TransactionOrigin origin = TransactionOrigin.manual,
  RecordStatus record = RecordStatus.confirmed,
}) => LedgerEntry(
  id: id,
  accountId: 'cartao',
  competence: oct,
  purchaseDate: oct.firstDay,
  amountCents: -cents,
  type: TransactionType.purchase,
  origin: origin,
  recordStatus: record,
  reconciliationStatus: origin == TransactionOrigin.manual ? status : null,
  categoryId: category,
);

TrackedOverview overview(List<LedgerEntry> entries, {List<Budget>? budgets}) =>
    trackedOverview(
      oct,
      entries: entries,
      trackedCategoryIds: const ['restaurantes', 'lazer', 'compras'],
      budgets: budgets ?? [fixed('lazer', 45000), fixed('restaurantes', 60000)],
    );

void main() {
  group('R10.4 bloco Acompanhados', () {
    test('F01 começo do mês: tudo zerado, Compras sem teto', () {
      final o = overview(const []);
      expect(o.lines.map((l) => l.categoryId), [
        'restaurantes',
        'lazer',
        'compras',
      ]);
      expect(o.spentCents, 0);
      expect(o.limitCents, 105000);
      expect(o.lines.last.evaluation, isNull);
      expect(o.awaitingCount, 0);
    });

    test('ordena do mais consumido para o menos; sem teto vai por último', () {
      final o = overview([
        spend('a', 'restaurantes', 55200), // 92%
        spend('b', 'lazer', 28000), // 62%
        spend('c', 'compras', 90000),
      ]);
      expect(o.lines.map((l) => l.categoryId), [
        'restaurantes',
        'lazer',
        'compras',
      ]);
      expect(o.lines.first.evaluation!.band, BudgetBand.attention);
      expect(o.spentCents, 173200);
    });

    test(
      'R11 conciliado e staging não contam; aguardando é contado à parte',
      () {
        final o = overview([
          spend('m1', 'lazer', 8000, status: ReconciliationStatus.reconciled),
          spend('i1', 'lazer', 8000, origin: TransactionOrigin.imported),
          spend('m2', 'lazer', 3000),
          spend('m3', 'compras', 1000, status: ReconciliationStatus.notFound),
          spend('s1', 'lazer', 9999, record: RecordStatus.staging),
        ]);
        final lazer = o.lines.firstWhere((l) => l.categoryId == 'lazer');
        expect(lazer.spentCents, 11000);
        expect(o.awaitingCount, 1);
      },
    );

    test('só soma tetos ativos no mês', () {
      final o = overview(
        const [],
        budgets: [
          fixed('lazer', 45000),
          Budget(
            id: 'antigo',
            categoryId: 'restaurantes',
            kind: BudgetKind.fixedAmount,
            amountCents: 99900,
            validFrom: YearMonth(2026, 1),
            validUntil: sep,
          ),
        ],
      );
      expect(o.limitCents, 45000);
    });
  });

  group('T02 variação contra o mês anterior', () {
    MonthSummary summary(YearMonth m, int spent) => MonthSummary(
      month: m,
      spentCents: spent,
      incomeCents: 0,
      spentByCategory: const {},
      spentByAccount: const {},
      spentByMerchant: const {},
      incomeByCategory: const {},
    );

    test('só entre meses completos', () {
      expect(
        spendingChangePercent(
          summary(oct, 112000),
          summary(sep, 100000),
          bothComplete: true,
        ),
        12,
      );
      expect(
        spendingChangePercent(
          summary(oct, 112000),
          summary(sep, 100000),
          bothComplete: false,
        ),
        isNull,
      );
    });

    test('mês anterior sem gasto não tem variação', () {
      expect(
        spendingChangePercent(
          summary(oct, 100),
          summary(sep, 0),
          bothComplete: true,
        ),
        isNull,
      );
    });
  });
}
