import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/analysis/application/limit_draft.dart';
import 'package:vilanance/budgets/application/tracking_service.dart';

void main() {
  const percent = BudgetTarget.percent(1007);
  const base = 456789;

  Budget fixed(int cents) => Budget(
    id: '$cents',
    categoryId: 'a',
    kind: BudgetKind.fixedAmount,
    amountCents: cents,
    validFrom: YearMonth(2026, 1),
  );

  LimitChange change(int cents) =>
      (target: BudgetTarget.fixed(cents), limitCents: cents);

  test('R10.12 o valor de partida quebrado é mais uma parada do arrasto', () {
    expect(draggedLimit(start: 12345, raw: 12400), 12345);
    expect(draggedLimit(start: 12345, raw: 12100), 12000);
    expect(draggedLimit(start: 12345, raw: 12700), 13000);
    expect(draggedLimit(start: 45679, raw: 46000), 46000);
  });

  test('R10.12 o arrasto do percentual para em 100% das entradas', () {
    expect(limitCeiling(percent, base), base);
    expect(limitCeiling(percent, null), isNull);
    expect(limitCeiling(const BudgetTarget.fixed(5000), base), isNull);

    int dragged(int start, int raw) =>
        draggedLimit(start: start, raw: raw, ceiling: 5000);
    expect(dragged(3000, 4100), 4000);
    expect(dragged(3000, 50000), 5000);
    expect(dragged(50000, 50000), 50000);
    expect(dragged(50000, 60000), 50000);
    expect(dragged(50000, 45000), 45000);
    expect(dragged(50000, 9000), 9000);
    expect(limitCeiling(percent, 300), 1000);
    expect(
      limitChange(
        current: percent,
        cents: base * 2,
        baseCents: base,
      )!.target.value,
      20000,
    );
  });

  test('R10.12 aumentar para em 100% das entradas; acima dele, só diminui', () {
    LimitChange? nudged(int points, int limit, {required bool up}) =>
        nudgedLimit(
          current: BudgetTarget.percent(points),
          limitCents: limit,
          baseCents: 5500,
          up: up,
        );
    expect(nudged(9091, 5000, up: true)!.target.value, 10000);
    expect(nudged(10000, 5500, up: true), isNull);
    expect(nudged(90000, 49500, up: true), isNull);
    expect(nudged(90000, 49500, up: false)!.limitCents, lessThan(49500));
  });

  test('R10.12 teto percentual vira o percentual equivalente', () {
    final changed = limitChange(
      current: const BudgetTarget.percent(1000),
      cents: 46000,
      baseCents: base,
    )!;

    expect(changed.target.kind, BudgetKind.percentOfIncome);
    expect(changed.target.value, 1007);
    expect(changed.limitCents, 45999);
  });

  test('R10.12 abaixo de 0,01% da base o percentual é recusado, não '
      'arredondado', () {
    expect(refusesPercent(percent, cents: 3999, baseCents: 40000000), isTrue);
    expect(
      limitChange(current: percent, cents: 3999, baseCents: 40000000),
      isNull,
    );
    expect(refusesPercent(percent, cents: 4000, baseCents: 40000000), isFalse);
    expect(refusesPercent(percent, cents: 1, baseCents: null), isFalse);
  });

  test('R10.12 o mesmo teto não é gravado de novo', () {
    expect(
      limitChange(current: percent, cents: 46000, baseCents: base),
      isNull,
    );
    expect(
      limitChange(
        current: const BudgetTarget.fixed(5000),
        cents: 5000,
        baseCents: null,
      ),
      isNull,
    );
  });

  test('R10.3 sem base o teto percentual só pode virar valor fixo', () {
    final changed = limitChange(
      current: percent,
      cents: 3000,
      baseCents: null,
    )!;

    expect(changed.target.kind, BudgetKind.fixedAmount);
    expect(changed.target.value, 3000);
  });

  test(
    'R10.12 o passo não empaca quando o percentual arredonda para baixo',
    () {
      final up = nudgedLimit(
        current: percent,
        limitCents: 45999,
        baseCents: base,
        up: true,
      )!;

      expect(up.limitCents, 47004);
    },
  );

  test('R10.12 no mínimo não há passo para baixo', () {
    expect(
      nudgedLimit(
        current: const BudgetTarget.fixed(1000),
        limitCents: 1000,
        baseCents: null,
        up: false,
      ),
      isNull,
    );
  });

  test('R10.12 a falha do ajuste antigo não apaga o mais novo', () {
    final drafts = LimitDrafts();
    final first = drafts.add('a', change(1000));
    drafts.add('a', change(2000));

    drafts.failed('a', first);

    expect(drafts.of('a')?.limitCents, 2000);
  });

  test('R10.12 a falha do ajuste mais novo volta ao que está gravado', () {
    final drafts = LimitDrafts();
    drafts.add('a', change(1000));
    final second = drafts.add('a', change(2000));

    drafts.failed('a', second);

    expect(drafts.of('a'), isNull);
  });

  test('R10.12 o ajuste só sai do rascunho quando o gravado o alcança', () {
    final drafts = LimitDrafts();
    final seq = drafts.add('a', change(2000));

    drafts.reconcile({'a': fixed(2000)});
    expect(drafts.of('a')?.limitCents, 2000);

    drafts.saved('a', seq);
    drafts.reconcile({'a': fixed(1000)});
    expect(drafts.of('a')?.limitCents, 2000);

    drafts.reconcile({'a': fixed(2000)});
    expect(drafts.of('a'), isNull);
  });
}
