import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

final oct = YearMonth(2026, 10);
final today = DateTime.utc(2026, 12, 3);

CoverageAccount account(
  String id, {
  DateTime? coveredUntil,
  DateTime? createdAt,
  bool importable = true,
  bool archived = false,
}) => CoverageAccount(
  id: id,
  createdAt: createdAt ?? DateTime.utc(2026, 1, 1),
  coveredUntil: coveredUntil,
  importable: importable,
  archived: archived,
);

void main() {
  test('R12.1 cobertura é o maior fim de período confirmado', () {
    final coverage = coverageByAccount([
      ConfirmedBatchPeriod('nu', DateTime.utc(2026, 9, 25)),
      ConfirmedBatchPeriod('nu', DateTime.utc(2026, 10, 25)),
      ConfirmedBatchPeriod('bb', DateTime.utc(2026, 10, 18)),
    ]);
    expect(coverage, {
      'nu': DateTime.utc(2026, 10, 25),
      'bb': DateTime.utc(2026, 10, 18),
    });
  });

  test('R12.2/R12.3 parcial diz o que falta (dias 26 a 31)', () {
    final result = monthCompleteness(
      oct,
      today: today,
      accounts: [account('nu', coveredUntil: DateTime.utc(2026, 10, 25))],
    );
    expect(result.status, MonthStatus.partial);
    final missing = result.missing.single;
    expect(missing.from, DateTime.utc(2026, 10, 26));
    expect(missing.to, DateTime.utc(2026, 10, 31));
  });

  test('R12.2 completo quando todas as contas cobrem o último dia', () {
    final result = monthCompleteness(
      oct,
      today: today,
      accounts: [
        account('nu', coveredUntil: DateTime.utc(2026, 11, 25)),
        account('bb', coveredUntil: DateTime.utc(2026, 10, 31)),
      ],
    );
    expect(result.status, MonthStatus.complete);
  });

  test('R12.4 mês atual é sempre "Em andamento"', () {
    final result = monthCompleteness(
      YearMonth(2026, 12),
      today: today,
      accounts: [account('nu', coveredUntil: DateTime.utc(2026, 12, 31))],
    );
    expect(result.status, MonthStatus.inProgress);
  });

  test('R12.5 conta sem lote não bloqueia mês anterior à criação', () {
    final result = monthCompleteness(
      oct,
      today: today,
      accounts: [
        account('nu', coveredUntil: DateTime.utc(2026, 10, 31)),
        account('nova', createdAt: DateTime.utc(2026, 11, 10)),
      ],
    );
    expect(result.status, MonthStatus.complete);
  });

  test('conta sem lote criada antes do mês bloqueia o mês inteiro', () {
    final result = monthCompleteness(
      oct,
      today: today,
      accounts: [account('bb', createdAt: DateTime.utc(2026, 9))],
    );
    expect(result.status, MonthStatus.partial);
    expect(result.missing.single.from, DateTime.utc(2026, 10, 1));
  });

  test('Carteira e contas arquivadas não contam', () {
    final result = monthCompleteness(
      oct,
      today: today,
      accounts: [
        account('carteira', importable: false),
        account('velha', archived: true),
      ],
    );
    expect(result.status, MonthStatus.complete);
  });

  test('R12.2 conta só as importáveis não arquivadas, cobertas ou não', () {
    final result = monthCompleteness(
      oct,
      today: today,
      accounts: [
        account('nu', coveredUntil: DateTime.utc(2026, 11, 25)),
        account('bb', coveredUntil: DateTime.utc(2026, 10, 18)),
        account('inter'),
        account('carteira', importable: false),
        account('velha', archived: true),
      ],
    );
    expect(result.accountCount, 3);
    expect(result.accountCount - result.missing.length, 1);
  });

  test('R12.5 conta criada depois do mês e sem lote fica fora do total', () {
    final result = monthCompleteness(
      oct,
      today: today,
      accounts: [
        account('nova', createdAt: DateTime.utc(2026, 11, 10)),
        account(
          'antiga-coberta',
          createdAt: DateTime.utc(2026, 11, 10),
          coveredUntil: DateTime.utc(2026, 10, 31),
        ),
      ],
    );
    expect(result.accountCount, 1);
    expect(result.missing, isEmpty);
  });
}
