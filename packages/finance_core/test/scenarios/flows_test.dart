import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

import '../support/builders.dart';
import '../support/ledger.dart';

final oct = YearMonth(2026, 10);
final nov = YearMonth(2026, 11);
final novemberStatement = BatchPeriod(d(10, 26), d(11, 25));

void expectNothingCountsTwice(TestLedger ledger, YearMonth month) {
  final summary = ledger.summary(month);
  expect(summary.spentCents, ledger.bankPlusOpenManuals(month));
  final reconciled = ledger.manualStatus.entries
      .where((e) => e.value == ReconciliationStatus.reconciled)
      .map((e) => e.key)
      .toSet();
  expect(ledger.absorbedBy.keys.toSet(), reconciled);
}

void main() {
  test('F01 um mês típico', () {
    final ledger = TestLedger();
    final lazerBudget = Budget(
      id: 'b',
      categoryId: leisure,
      kind: BudgetKind.fixedAmount,
      amountCents: 45000,
      validFrom: YearMonth(2026, 1),
    );

    // Dia 4: cinema no cartão.
    ledger.addManual(manual(3750, date: d(10, 4), id: 'cinema'));
    expect(ledger.summary(oct).spentIn(leisure), 3750);

    // Dia 12: pizza em dinheiro — não será conferida.
    ledger.addManual(
      manual(
        6000,
        date: d(10, 12),
        account: wallet,
        category: restaurants,
        status: initialReconciliationStatus(AccountKind.wallet),
        id: 'pizza',
      ),
    );
    // Dia 28: compra depois do fechamento.
    ledger.addManual(
      manual(30000, date: d(10, 28), category: shopping, id: 'tenis'),
    );

    // Dia 25: fatura de outubro.
    final result = ledger.receive('lote-out', [
      imported(3750, date: d(10, 4), id: 'i-cinema', category: leisure),
      imported(1890, date: d(10, 10), id: 'i-uber', category: transport),
      imported(4590, date: d(10, 9), id: 'i-ifood', category: restaurants),
      imported(25000, date: d(10, 20), id: 'i-mercado', category: groceries),
    ], octoberStatement);

    expect(result.automaticPairs.single.manual.id, 'cinema');
    expect(result.notLaunched.single.id, 'i-ifood');
    expect(result.stillAwaiting.single.id, 'tenis');

    final summary = ledger.summary(oct);
    // cinema 37,50 (uma vez) + pizza 60 + tênis 300 + uber + ifood + mercado
    expect(summary.spentCents, 3750 + 6000 + 30000 + 1890 + 4590 + 25000);
    expect(summary.spentIn(leisure), 3750);
    expectNothingCountsTwice(ledger, oct);

    final ev = evaluateBudget(
      lazerBudget,
      spentCents: summary.spentIn(leisure),
      monthIncomeCents: summary.incomeCents,
    );
    expect(ev.band, BudgetBand.within);

    // Outubro ainda parcial: falta a fatura de novembro para 26 a 31.
    final status = monthCompleteness(
      oct,
      today: d(11, 1),
      accounts: [
        CoverageAccount(
          id: nubankCard,
          createdAt: d(1, 1),
          coveredUntil: octoberStatement.end,
        ),
      ],
    );
    expect(status.missing.single.from, d(10, 26));
  });

  test('F02 par sugerido com gorjeta', () {
    final ledger = TestLedger()
      ..addManual(
        manual(8000, date: d(10, 12), description: 'Bar do Zé', id: 'bar'),
      );
    final result = ledger.receive('lote', [
      imported(8800, date: d(10, 12), description: 'PAG*BARDOZE', id: 'i-bar'),
    ], octoberStatement);

    final pair = result.suggestedPairs.single;
    expect(pair.spendDifferenceCents, 800);
    final merged = mergePair(pair);
    expect(merged.cleanDescription, 'Bar do Zé');
    expect(ledger.summary(oct).spentIn(leisure), 8800);
    expectNothingCountsTwice(ledger, oct);

    final rule = proposeLearnedRules(result.pairs, const []).single;
    expect(rule.pattern, 'PAG*BARDOZE');
    expect(rule.cleanName, 'Bar do Zé');
    expect(rule.categoryId, leisure);
  });

  test('F03 compra depois do fechamento', () {
    final ledger = TestLedger()
      ..addManual(
        manual(30000, date: d(10, 28), category: shopping, id: 'tenis'),
      );
    final first = ledger.receive('out', [], octoberStatement);
    expect(first.stillAwaiting.single.id, 'tenis');
    expect(ledger.manualStatus['tenis'], ReconciliationStatus.awaiting);

    final second = ledger.receive('nov', [
      imported(30000, date: d(10, 28), id: 'i-tenis'),
    ], novemberStatement);
    expect(second.automaticPairs.single.manual.id, 'tenis');
    expect(ledger.summary(oct).spentIn(shopping), 30000);
    expectNothingCountsTwice(ledger, oct);

    final status = monthCompleteness(
      oct,
      today: d(11, 26),
      accounts: [
        CoverageAccount(
          id: nubankCard,
          createdAt: d(1, 1),
          coveredUntil: novemberStatement.end,
        ),
      ],
    );
    expect(status.status, MonthStatus.complete);
  });

  test('F04 gasto esquecido conta no teto e aparece como não lançado', () {
    final ledger = TestLedger();
    final result = ledger.receive('lote', [
      imported(4590, date: d(10, 9), category: restaurants, id: 'i-ifood'),
    ], octoberStatement);
    expect(result.notLaunched.single.id, 'i-ifood');
    expect(ledger.summary(oct).spentIn(restaurants), 4590);
  });

  test('F05 compra cancelada: não encontrada, excluída, teto recalculado', () {
    final ledger = TestLedger()
      ..addManual(
        manual(15000, date: d(10, 10), category: shopping, id: 'online'),
      );
    final result = ledger.receive('lote', [], octoberStatement);
    expect(result.notFound.single.id, 'online');
    // Continua contando enquanto existir (R11.8).
    expect(ledger.summary(oct).spentIn(shopping), 15000);

    ledger.deleteManual('online');
    expect(ledger.summary(oct).spentIn(shopping), 0);
  });

  test('F06 parcelado: 10 parcelas aguardando, a 1ª une com a fatura', () {
    final ledger = TestLedger();
    final parts = splitIntoInstallments(-120000, 10);
    for (final p in parts) {
      ledger.addManual(
        manual(
          -p.amountCents,
          date: d(10, 15),
          category: shopping,
          installment: p.installment,
          groupId: 'celular',
          id: 'cel-${p.installment.number}',
        ),
      );
    }
    expect(ledger.summary(oct).spentIn(shopping), 12000);
    expect(ledger.summary(nov).spentIn(shopping), 12000);

    final result = ledger.receive('lote', [
      imported(
        12000,
        date: d(10, 15),
        description: 'MAGALU 01/10',
        installment: Installment(1, 10),
        id: 'i-magalu-1',
      ),
    ], octoberStatement);
    expect(result.automaticPairs.single.manual.id, 'cel-1');
    expect(result.stillAwaiting, hasLength(9));
    expect(ledger.summary(oct).spentIn(shopping), 12000);
    expectNothingCountsTwice(ledger, oct);
  });

  test('F07 desfazer recebimento restaura os manuais', () {
    final ledger = TestLedger()
      ..addManual(manual(3750, date: d(10, 4), id: 'cinema'))
      ..addManual(manual(8000, date: d(10, 12), id: 'bar'));
    ledger.receive('errado', [
      imported(3750, date: d(10, 4), id: 'i1'),
      imported(8800, date: d(10, 12), id: 'i2'),
      imported(1890, date: d(10, 10), category: transport, id: 'i3'),
    ], octoberStatement);
    expect(ledger.summary(oct).spentCents, 3750 + 8800 + 1890);

    ledger.undoBatch('errado');
    expect(ledger.manualStatus['cinema'], ReconciliationStatus.awaiting);
    expect(ledger.manualStatus['bar'], ReconciliationStatus.awaiting);
    expect(ledger.imported, isEmpty);
    // Valores originais dos manuais de volta.
    expect(ledger.summary(oct).spentCents, 3750 + 8000);
    expectNothingCountsTwice(ledger, oct);
  });

  test('R11.10 separar: os dois passam a contar separados', () {
    final ledger = TestLedger()
      ..addManual(manual(8000, date: d(10, 12), id: 'bar'));
    ledger.receive('lote', [
      imported(8800, date: d(10, 12), id: 'i-bar'),
    ], octoberStatement);
    expect(ledger.summary(oct).spentCents, 8800);

    ledger.unpair('bar');
    expect(ledger.manualStatus['bar'], ReconciliationStatus.notFound);
    expect(ledger.summary(oct).spentCents, 8800 + 8000);
    expectNothingCountsTwice(ledger, oct);
  });
}
