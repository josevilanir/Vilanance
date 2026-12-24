import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

final oct = YearMonth(2026, 10);

Budget fixed(int cents, {YearMonth? from, YearMonth? until, String id = 'b'}) =>
    Budget(
      id: id,
      categoryId: 'lazer',
      kind: BudgetKind.fixedAmount,
      amountCents: cents,
      validFrom: from ?? YearMonth(2026, 1),
      validUntil: until,
    );

Budget percent(int bp, {String category = 'lazer', String id = 'p'}) => Budget(
  id: id,
  categoryId: category,
  kind: BudgetKind.percentOfIncome,
  basisPoints: bp,
  validFrom: YearMonth(2026, 1),
);

BudgetBand band(int spent, int limit) => bandFor(spent, limit);

void main() {
  group('R10.5 faixas', () {
    test('dentro até 79%, atenção de 80% a 100%, estourado acima', () {
      expect(band(35999, 45000), BudgetBand.within); // 79,99%
      expect(band(36000, 45000), BudgetBand.attention); // 80%
      expect(band(45000, 45000), BudgetBand.attention); // 100%
      expect(band(45001, 45000), BudgetBand.exceeded);
    });

    test('F01 Lazer R\$ 504 de R\$ 450 = 112% estourado', () {
      final ev = evaluateBudget(
        fixed(45000),
        spentCents: 50400,
        monthIncomeCents: 0,
      );
      expect(ev.band, BudgetBand.exceeded);
      expect(ev.percentUsed, 112);
    });
  });

  group('R10.3 base do percentual', () {
    test('usa as entradas do mês', () {
      final ev = evaluateBudget(
        percent(1000),
        spentCents: 30000,
        monthIncomeCents: 450000,
        referenceIncomeCents: 999999,
      );
      expect(ev.limitCents, 45000);
      expect(ev.basis, IncomeBasis.monthIncome);
    });

    test('sem entradas, usa a renda de referência', () {
      final ev = evaluateBudget(
        percent(1250),
        spentCents: 0,
        monthIncomeCents: 0,
        referenceIncomeCents: 400000,
      );
      expect(ev.limitCents, 50000);
      expect(ev.basis, IncomeBasis.referenceIncome);
    });

    test('sem nenhuma, "Aguardando entradas"', () {
      final ev = evaluateBudget(
        percent(500),
        spentCents: 12180,
        monthIncomeCents: 0,
      );
      expect(ev.band, BudgetBand.awaitingBase);
      expect(ev.limitCents, isNull);
      expect(ev.percentUsed, isNull);
    });

    test('T12 a base mostrada no cabeçalho segue a mesma ordem', () {
      expect(incomeBase(450000, 999999), (
        cents: 450000,
        basis: IncomeBasis.monthIncome,
      ));
      expect(incomeBase(0, 400000), (
        cents: 400000,
        basis: IncomeBasis.referenceIncome,
      ));
      expect(incomeBase(0, null), (cents: null, basis: IncomeBasis.none));
      expect(incomeBase(0, 0), (cents: null, basis: IncomeBasis.none));
    });

    test('arredonda o limite ao centavo sem double', () {
      final ev = evaluateBudget(
        percent(333),
        spentCents: 0,
        monthIncomeCents: 100001,
      );
      expect(ev.limitCents, 3330); // 3330,03 → 3330
    });
  });

  group('R10.6 vigência', () {
    test('alterar encerra o atual no mês anterior e cria um novo', () {
      final current = fixed(45000, id: 'old');
      final next = fixed(50000, from: oct, id: 'new');
      final change = replaceBudget(current, next, oct);
      expect(change.closed!.validUntil, YearMonth(2026, 9));
      expect(change.removedId, isNull);
      expect(
        activeBudget('lazer', YearMonth(2026, 9), [change.closed!, next])!.id,
        'old',
      );
      expect(activeBudget('lazer', oct, [change.closed!, next])!.id, 'new');
    });

    test('teto criado no próprio mês é substituído, não encerrado', () {
      final current = fixed(45000, from: oct, id: 'old');
      final change = replaceBudget(
        current,
        fixed(1, from: oct, id: 'new'),
        oct,
      );
      expect(change.closed, isNull);
      expect(change.removedId, 'old');
    });
  });

  group('R3.4 encerrar teto', () {
    test('encerra no mês anterior; o mês atual fica sem teto', () {
      final change = endBudget(fixed(45000, id: 'old'), oct);
      expect(change.closed!.validUntil, YearMonth(2026, 9));
      expect(change.removedId, isNull);
      expect(activeBudget('lazer', oct, [change.closed!]), isNull);
    });

    test('teto que começou no próprio mês nunca valeu: é removido', () {
      final change = endBudget(fixed(45000, from: oct, id: 'old'), oct);
      expect(change.closed, isNull);
      expect(change.removedId, 'old');
    });
  });

  group('T12 conversão em tempo real', () {
    test('percentual da base, arredondado ao centavo', () {
      expect(percentOfCents(800000, 1250), 100000); // 12,5% de R$ 8.000
      expect(percentOfCents(333333, 1000), 33333); // 33.333,3 → 33.333
      expect(percentOfCents(5, 1000), 1); // 0,5 → 1
    });

    test('valor fixo vira percentual da base, ao centésimo de ponto', () {
      expect(basisPointsOf(100000, 800000), 1250);
      expect(basisPointsOf(10000, 300000), 333); // 3,333…% → 3,33%
      expect(basisPointsOf(10000, 0), isNull);
    });

    test('R10.12 percentual só expressa valor a partir de 0,01% da base', () {
      expect(canBePercentOf(3999, 40000000), isFalse);
      expect(canBePercentOf(4000, 40000000), isTrue);
    });
  });

  group('T12 média dos últimos 3 meses', () {
    test('conta só os meses com algum dado', () {
      expect(averageSpentCents([30000, null, 10000]), 20000);
      expect(averageSpentCents([0, 0, 9000]), 3000);
    });

    test('arredonda ao centavo mais próximo', () {
      expect(averageSpentCents([100, 100, 101]), 100);
      expect(averageSpentCents([100, 101]), 101); // 100,5 → 101
    });

    test('sem nenhum mês com dados, não há média', () {
      expect(averageSpentCents([null, null, null]), isNull);
      expect(averageSpentCents([]), isNull);
    });
  });

  test('R10.7 percentuais somando mais de 100% geram aviso', () {
    expect(
      percentBudgetsExceedIncome([
        percent(6000, id: 'a'),
        percent(4000, category: 'x', id: 'b'),
      ], oct),
      isFalse,
    );
    expect(
      percentBudgetsExceedIncome([
        percent(6000, id: 'a'),
        percent(4001, category: 'x', id: 'b'),
      ], oct),
      isTrue,
    );
  });

  test('R10.9 prévia no "+ Lançar": R\$ 280 → R\$ 317 de R\$ 450', () {
    final preview = previewBudget(
      fixed(45000),
      spentCents: 28000,
      spentDeltaCents: 3700,
      monthIncomeCents: 0,
    );
    expect(preview.before.percentUsed, 62);
    expect(preview.after.spentCents, 31700);
    expect(preview.after.percentUsed, 70);
    expect(preview.changesBand, isFalse);
  });

  test('R10.8 prévia detecta mudança de faixa', () {
    final preview = previewBudget(
      fixed(60000),
      spentCents: 45000,
      spentDeltaCents: 10200,
      monthIncomeCents: 0,
    );
    expect(preview.before.band, BudgetBand.within);
    expect(preview.after.band, BudgetBand.attention);
    expect(preview.changesBand, isTrue);
  });
}
