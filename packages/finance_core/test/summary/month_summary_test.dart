import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

final oct = YearMonth(2026, 10);
var _n = 0;

LedgerEntry e(
  int amountCents,
  TransactionType type, {
  String category = 'c',
  String account = 'nu',
  TransactionOrigin origin = TransactionOrigin.imported,
  RecordStatus record = RecordStatus.confirmed,
  ReconciliationStatus? reconciliation,
  bool ownTransfer = false,
  YearMonth? month,
  String? merchant,
  bool investment = false,
  int others = 0,
}) => LedgerEntry(
  id: 'e${_n++}',
  accountId: account,
  competence: month ?? oct,
  purchaseDate: (month ?? oct).firstDay,
  amountCents: amountCents,
  type: type,
  origin: origin,
  recordStatus: record,
  reconciliationStatus: reconciliation,
  categoryId: category,
  ownTransfer: ownTransfer,
  merchant: merchant,
  isInvestment: investment,
  othersCents: others,
);

void main() {
  test('§5.2 compra, tarifa e IOF somam; estorno abate', () {
    final s = summarizeMonth(oct, [
      e(-10000, TransactionType.purchase, category: 'compras'),
      e(-77, TransactionType.iof, category: 'tarifas'),
      e(-2990, TransactionType.fee, category: 'tarifas'),
      e(3000, TransactionType.refund, category: 'compras'),
    ]);
    expect(s.spentCents, 10000 + 77 + 2990 - 3000);
    expect(s.spentIn('compras'), 7000);
    expect(s.spentIn('tarifas'), 3067);
  });

  test('§5.2 pagamento de fatura e transferência própria ficam fora', () {
    final s = summarizeMonth(oct, [
      e(-150000, TransactionType.billPayment),
      e(-50000, TransactionType.transferOut, ownTransfer: true),
      e(50000, TransactionType.transferIn, ownTransfer: true),
    ]);
    expect(s.spentCents, 0);
    expect(s.incomeCents, 0);
  });

  test(
    '§5.2 Pix para terceiros é gasto; Pix recebido e salário são entrada',
    () {
      final s = summarizeMonth(oct, [
        e(-12000, TransactionType.transferOut),
        e(450000, TransactionType.income),
        e(20000, TransactionType.transferIn),
      ]);
      expect(s.spentCents, 12000);
      expect(s.incomeCents, 470000);
      expect(s.freeCents, 470000 - 12000);
    },
  );

  test('R11.6 manual conciliado não conta; o importado conta', () {
    final s = summarizeMonth(oct, [
      e(
        -8000,
        TransactionType.purchase,
        origin: TransactionOrigin.manual,
        reconciliation: ReconciliationStatus.reconciled,
      ),
      e(-8800, TransactionType.purchase),
    ]);
    expect(s.spentCents, 8800);
  });

  test('R10.4 manuais aguardando e não encontrados contam', () {
    final s = summarizeMonth(oct, [
      e(
        -3750,
        TransactionType.purchase,
        origin: TransactionOrigin.manual,
        reconciliation: ReconciliationStatus.awaiting,
      ),
      e(
        -15000,
        TransactionType.purchase,
        origin: TransactionOrigin.manual,
        reconciliation: ReconciliationStatus.notFound,
      ),
      e(
        -4500,
        TransactionType.purchase,
        origin: TransactionOrigin.manual,
        reconciliation: ReconciliationStatus.none,
      ),
    ]);
    expect(s.spentCents, 3750 + 15000 + 4500);
  });

  test('R4.3 staging nunca aparece nos números', () {
    final s = summarizeMonth(oct, [
      e(-9999, TransactionType.purchase, record: RecordStatus.staging),
    ]);
    expect(s.spentCents, 0);
  });

  test('R1 só soma a competência pedida', () {
    final s = summarizeMonth(oct, [
      e(-1000, TransactionType.purchase),
      e(-2000, TransactionType.purchase, month: YearMonth(2026, 11)),
    ]);
    expect(s.spentCents, 1000);
  });

  test('agrupa por conta e por estabelecimento', () {
    final s = summarizeMonth(oct, [
      e(-1000, TransactionType.purchase, account: 'nu', merchant: 'iFood'),
      e(-2000, TransactionType.purchase, account: 'bb', merchant: 'iFood'),
    ]);
    expect(s.spentByAccount, {'nu': 1000, 'bb': 2000});
    expect(s.spentByMerchant, {'iFood': 3000});
  });

  test('R2.4 entradas por categoria somam exatamente o total de entradas', () {
    final s = summarizeMonth(oct, [
      e(450000, TransactionType.income, category: 'salario'),
      e(20000, TransactionType.transferIn, category: 'outras'),
      e(5000, TransactionType.income, category: 'salario'),
      e(99999, TransactionType.income, record: RecordStatus.staging),
      e(
        7000,
        TransactionType.income,
        origin: TransactionOrigin.manual,
        reconciliation: ReconciliationStatus.reconciled,
      ),
      e(50000, TransactionType.transferIn, ownTransfer: true),
      e(3000, TransactionType.refund, category: 'compras'),
      e(100, TransactionType.income, month: YearMonth(2026, 11)),
    ]);
    expect(s.incomeByCategory, {'salario': 455000, 'outras': 20000});
    expect(
      s.incomeByCategory.values.fold<int>(0, (a, b) => a + b),
      s.incomeCents,
    );
  });

  test('R2.4 entrada sem categoria fica na chave nula', () {
    final s = summarizeMonth(oct, [
      LedgerEntry(
        id: 'sem',
        accountId: 'nu',
        competence: oct,
        purchaseDate: oct.firstDay,
        amountCents: 1200,
        type: TransactionType.income,
        origin: TransactionOrigin.imported,
        recordStatus: RecordStatus.confirmed,
      ),
    ]);
    expect(s.incomeByCategory, {null: 1200});
  });

  test(
    'R19.2 o total com a parte dos outros soma o da dona e o dos outros',
    () {
      final s = summarizeMonth(oct, [
        LedgerEntry(
          id: 'dividida',
          accountId: 'nu',
          competence: oct,
          purchaseDate: oct.firstDay,
          amountCents: -10000,
          othersCents: -4000,
          type: TransactionType.purchase,
          origin: TransactionOrigin.manual,
          recordStatus: RecordStatus.confirmed,
        ),
      ]);
      expect(s.spentCents, 6000);
      expect(s.totalSpentCents, 10000);
    },
  );

  test('R15.2 aporte não soma em gastos, categoria, conta nem loja', () {
    final s = summarizeMonth(oct, [
      e(-10000, TransactionType.purchase, category: 'compras', merchant: 'A'),
      e(
        -50000,
        TransactionType.transferOut,
        category: 'investimento',
        account: 'bb',
        merchant: 'Aplicação RDB',
        investment: true,
      ),
    ]);
    expect(s.spentCents, 10000);
    expect(s.spentByCategory, {'compras': 10000});
    expect(s.spentByAccount, {'nu': 10000});
    expect(s.spentByMerchant, {'A': 10000});
    expect(s.investedOutCents, 50000);
  });

  test('R15.2 resgate não soma em entradas nem por categoria', () {
    final s = summarizeMonth(oct, [
      e(400000, TransactionType.income, category: 'salario'),
      e(70000, TransactionType.transferIn, investment: true),
    ]);
    expect(s.incomeCents, 400000);
    expect(s.incomeByCategory, {'salario': 400000});
    expect(s.investedInCents, 70000);
  });

  test('R10.3 resgate não muda o limite de um teto percentual', () {
    final s = summarizeMonth(oct, [
      e(400000, TransactionType.income),
      e(100000, TransactionType.transferIn, investment: true),
    ]);
    final evaluation = evaluateBudget(
      Budget(
        id: 'b',
        categoryId: 'lazer',
        kind: BudgetKind.percentOfIncome,
        basisPoints: 1000,
        validFrom: oct,
      ),
      spentCents: 0,
      monthIncomeCents: s.incomeCents,
    );
    expect(evaluation.limitCents, 40000);
  });

  test('R15.2 livre no mês é entradas menos gastos e investido líquido', () {
    final s = summarizeMonth(oct, [
      e(400000, TransactionType.income),
      e(-100000, TransactionType.purchase),
      e(-80000, TransactionType.transferOut, investment: true),
      e(30000, TransactionType.transferIn, investment: true),
    ]);
    expect(s.investedOutCents, 80000);
    expect(s.investedInCents, 30000);
    expect(s.netInvestedCents, 50000);
    expect(s.freeCents, 250000);
  });

  test('R15.2 resgate maior que o aporte aumenta o livre no mês', () {
    final s = summarizeMonth(oct, [
      e(100000, TransactionType.income),
      e(25000, TransactionType.transferIn, investment: true),
    ]);
    expect(s.netInvestedCents, -25000);
    expect(s.hasInvestment, isTrue);
    expect(s.isEmpty, isFalse);
    expect(summarizeMonth(oct, const []).isEmpty, isTrue);
    expect(s.freeCents, 125000);
  });

  for (final (name, excluded) in [
    (
      'R11.6 manual conciliado fica fora do investido',
      e(
        -8000,
        TransactionType.purchase,
        origin: TransactionOrigin.manual,
        reconciliation: ReconciliationStatus.reconciled,
        investment: true,
      ),
    ),
    (
      'R4.3 staging fica fora do investido',
      e(
        -8000,
        TransactionType.transferOut,
        record: RecordStatus.staging,
        investment: true,
      ),
    ),
    (
      'R2.2 transferência própria fica fora do investido',
      e(
        -8000,
        TransactionType.transferOut,
        ownTransfer: true,
        investment: true,
      ),
    ),
  ]) {
    test(name, () {
      final s = summarizeMonth(oct, [
        e(-500, TransactionType.transferOut, investment: true),
        excluded,
      ]);
      expect(s.investedOutCents, 500);
    });
  }

  test('R19.2 no investido vale só a parte da dona', () {
    final s = summarizeMonth(oct, [
      e(-10000, TransactionType.transferOut, others: -4000, investment: true),
    ]);
    expect(s.investedOutCents, 6000);
  });
}
