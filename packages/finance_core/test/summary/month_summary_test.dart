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
      expect(s.balanceCents, 470000 - 12000);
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
}
