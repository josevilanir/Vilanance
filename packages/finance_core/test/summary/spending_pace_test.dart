import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

final feb = YearMonth(2026, 2);
final sep = YearMonth(2026, 9);
final oct = YearMonth(2026, 10);
final nov = YearMonth(2026, 11);
var _n = 0;

LedgerEntry entry(
  DateTime date,
  int amountCents, {
  YearMonth? competence,
  TransactionType type = TransactionType.purchase,
  TransactionOrigin origin = TransactionOrigin.imported,
  RecordStatus record = RecordStatus.confirmed,
  ReconciliationStatus? reconciliation,
  bool ownTransfer = false,
}) => LedgerEntry(
  id: 'e${_n++}',
  accountId: 'nu',
  competence: competence ?? YearMonth.of(date),
  purchaseDate: date,
  amountCents: amountCents,
  type: type,
  origin: origin,
  recordStatus: record,
  reconciliationStatus: reconciliation,
  ownTransfer: ownTransfer,
);

DateTime day(int d, [YearMonth? month]) =>
    DateTime.utc((month ?? oct).year, (month ?? oct).month, d);

List<int> curve(
  List<LedgerEntry> entries, {
  required DateTime today,
  YearMonth? month,
}) => dailyCumulativeSpend(month ?? oct, entries, today: today);

int? projection(
  List<LedgerEntry> entries, {
  required DateTime today,
  YearMonth? month,
}) => projectMonthEnd(month ?? oct, entries, today: today);

void main() {
  final closed = DateTime.utc(2026, 11, 5);

  group('R20.1 curva acumulada', () {
    test('R20.1 índice 0 é o dia 1 e cada dia soma ao anterior', () {
      final result = curve([
        entry(day(1), -1000),
        entry(day(3), -500),
        entry(day(3), -250),
      ], today: day(4));
      expect(result, [1000, 1000, 1750, 1750]);
    });

    test('R20.1 mês passado tem todos os dias e termina no gasto do mês', () {
      final entries = [
        entry(day(1), -10000),
        entry(day(12), 3000, type: TransactionType.refund),
        entry(day(15), -8000, reconciliation: ReconciliationStatus.reconciled),
        entry(day(15), -8800),
        entry(day(20), 450000, type: TransactionType.income),
        entry(day(31), -77, type: TransactionType.iof),
        entry(day(5, sep), -4000, competence: oct),
        entry(day(9), -2000, competence: nov),
      ];
      final result = curve(entries, today: closed);
      expect(result, hasLength(31));
      expect(result.last, summarizeMonth(oct, entries).spentCents);
      expect(result.last, 19877);
    });

    test('R20.1 mês sem lançamento é uma curva de zeros', () {
      expect(curve([], today: day(3)), [0, 0, 0]);
    });

    test('R11.6 manual conciliado não entra na curva', () {
      final result = curve([
        entry(
          day(1),
          -8000,
          origin: TransactionOrigin.manual,
          reconciliation: ReconciliationStatus.reconciled,
        ),
        entry(day(2), -8800),
      ], today: day(2));
      expect(result, [0, 8800]);
    });

    test('R4.3 staging não entra na curva', () {
      final result = curve([
        entry(day(1), -9999, record: RecordStatus.staging),
      ], today: day(1));
      expect(result, [0]);
    });

    test('R20.1 transferência própria e entrada não entram na curva', () {
      final result = curve([
        entry(
          day(1),
          -50000,
          type: TransactionType.transferOut,
          ownTransfer: true,
        ),
        entry(day(1), 450000, type: TransactionType.income),
      ], today: day(1));
      expect(result, [0]);
    });
  });

  group('R20.2 dia da compra', () {
    test('R20.2 parcela antiga (R1.3) cai no dia da compra', () {
      final result = curve([
        entry(DateTime.utc(2026, 7, 3), -5000, competence: oct),
      ], today: day(4));
      expect(result, [0, 0, 5000, 5000]);
    });

    test('R20.2 dia 31 em mês curto vai para o último dia', () {
      final result = curve(
        [entry(DateTime.utc(2026, 1, 31), -7000, competence: feb)],
        month: feb,
        today: closed,
      );
      expect(result, hasLength(28));
      expect(result[26], 0);
      expect(result.last, 7000);
    });
  });

  test('R20.3 estorno abate no dia dele e a curva desce', () {
    final result = curve([
      entry(day(1), -10000),
      entry(day(2), 4000, type: TransactionType.refund),
    ], today: day(2));
    expect(result, [10000, 6000]);
  });

  group('R20.4 até hoje', () {
    test('R20.4 data futura fica fora da curva', () {
      final result = curve([
        entry(day(1), -1000),
        entry(day(20), -9000),
      ], today: day(2));
      expect(result, [1000, 1000]);
    });

    test('R20.4 a hora do dia não influencia', () {
      final result = curve([
        entry(DateTime(2026, 10, 2, 23, 59), -1000),
      ], today: DateTime(2026, 10, 2));
      expect(result, [0, 1000]);
    });

    test('R20.4 mês futuro não tem curva', () {
      final result = curve(
        [entry(day(1, nov), -1000)],
        month: nov,
        today: day(18),
      );
      expect(result, isEmpty);
    });
  });

  group('R20.7 diferença até o mesmo dia', () {
    test('R20.7 compara com o mesmo dia do mês anterior', () {
      expect(paceDifference([100, 300], [50, 700, 9000]), (
        day: 2,
        cents: -400,
      ));
      expect(paceDifference([100, 900], [50, 700, 9000]), (day: 2, cents: 200));
    });

    test('R20.7 sem diferença dá zero', () {
      expect(paceDifference([0, 700], [100, 700]), (day: 2, cents: 0));
    });

    test('R20.7 mês anterior mais curto para no último dia dele', () {
      final current = [for (var d = 1; d <= 31; d++) d * 100];
      final before = [for (var d = 1; d <= 28; d++) d * 10];
      expect(paceDifference(current, before), (day: 28, cents: 2800 - 280));
    });

    test('R20.7 sem uma das curvas não há comparação', () {
      expect(paceDifference([], [100]), isNull);
      expect(paceDifference([100], []), isNull);
    });
  });

  group('R20.5 projeção', () {
    test('R20.5 421860 no dia 18 de 31 projeta 726537', () {
      expect(projection([entry(day(5), -421860)], today: day(18)), 726537);
    });

    test('R20.5 arredonda para baixo quando a fração é menor que meio', () {
      expect(projection([entry(day(1), -100)], today: day(3)), 1033);
    });

    test('R20.5 meio centavo arredonda para cima', () {
      final result = projection(
        [entry(day(1, sep), -1)],
        month: sep,
        today: day(4, sep),
      );
      expect(result, 8);
    });

    test('R20.5 data futura não entra na base mas segura o piso', () {
      final result = projection([
        entry(day(1), -1800),
        entry(day(25), -500000),
      ], today: day(18));
      expect(result, 501800);
    });

    test('R20.5 data futura pequena não altera a projeção', () {
      final result = projection([
        entry(day(1), -1800),
        entry(day(25), -100),
      ], today: day(18));
      expect(result, 3100);
    });
  });

  group('R20.6 sem projeção', () {
    final spent = [entry(day(1), -1000)];

    test('R20.6 dia 2 não projeta e dia 3 projeta', () {
      expect(projection(spent, today: day(2)), isNull);
      expect(projection(spent, today: day(3)), 10333);
    });

    test('R20.6 mês passado não projeta', () {
      expect(projection(spent, today: closed), isNull);
    });

    test('R20.6 mês futuro não projeta', () {
      expect(projection(spent, today: DateTime.utc(2026, 9, 18)), isNull);
    });

    test('R20.6 gasto zero não projeta', () {
      expect(projection([], today: day(18)), isNull);
    });

    test('R20.6 estorno maior que o gasto não projeta', () {
      final result = projection([
        entry(day(1), -1000),
        entry(day(2), 3000, type: TransactionType.refund),
      ], today: day(18));
      expect(result, isNull);
    });

    test('R20.6 só lançamento com data futura não projeta', () {
      expect(projection([entry(day(25), -1000)], today: day(18)), isNull);
    });
  });
}
