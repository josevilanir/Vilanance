import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

final oct = YearMonth(2026, 10);

LedgerEntry entry(
  int amountCents, {
  YearMonth? month,
  bool investment = true,
  RecordStatus record = RecordStatus.confirmed,
}) => LedgerEntry(
  id: '$amountCents-$month',
  accountId: 'nu',
  competence: month ?? oct,
  purchaseDate: (month ?? oct).firstDay,
  amountCents: amountCents,
  type: amountCents < 0
      ? TransactionType.transferOut
      : TransactionType.transferIn,
  origin: TransactionOrigin.imported,
  recordStatus: record,
  isInvestment: investment,
);

void main() {
  test('R15.4 guardado acumula aportes menos resgates até o mês dado', () {
    final entries = [
      entry(-30000, month: oct.addMonths(-13)),
      entry(-20000, month: oct.previous),
      entry(5000),
      entry(-99999, month: oct.next),
      entry(-7000, investment: false),
      entry(-8000, record: RecordStatus.staging),
    ];
    expect(investedBalance(entries, oct), 45000);
    expect(investedBalance(entries, oct.previous), 50000);
  });

  test('R15.4 guardado fica negativo quando só houve resgate', () {
    expect(investedBalance([entry(5000)], oct), -5000);
  });

  test('R15.3 progresso é o líquido sobre a meta', () {
    expect(goalProgress(25000, 100000), 0.25);
    expect(goalProgress(100000, 100000), 1);
  });

  test('R15.3 progresso não passa de 100% nem fica abaixo de zero', () {
    expect(goalProgress(150000, 100000), 1);
    expect(goalProgress(-5000, 100000), 0);
  });

  test('R15.3 sem meta não há progresso', () {
    expect(goalProgress(5000, null), isNull);
    expect(goalProgress(5000, 0), isNull);
  });

  test('R20.1 a curva do ritmo ignora o aporte', () {
    final curve = dailyCumulativeSpend(oct, [
      entry(-1000, investment: false),
      entry(-50000),
    ], today: DateTime.utc(2026, 10, 2));
    expect(curve, [1000, 1000]);
  });
}
