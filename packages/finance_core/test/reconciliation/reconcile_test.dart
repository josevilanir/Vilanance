import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

import '../support/builders.dart';

ReconciliationResult run(
  List<ImportedEntry> imp,
  List<ManualEntry> man, {
  BatchPeriod? period,
}) => reconcile(
  imported: imp,
  manuals: man,
  period: period ?? octoberStatement,
  trackedCategoryIds: tracked,
);

void main() {
  group('R11.2 par automático', () {
    test('mesma conta, mesma data e mesmo valor une sem perguntar', () {
      final m = manual(3750, date: d(10, 4));
      final i = imported(3750, date: d(10, 4));
      final r = run([i], [m]);
      expect(r.pairs.single.kind, PairKind.automatic);
      expect(r.pairs.single.manual.id, m.id);
      expect(r.pairs.single.imported.id, i.id);
      expect(r.unmatchedImported, isEmpty);
    });

    test('outra conta nunca forma par', () {
      final m = manual(3750, date: d(10, 4), account: bbChecking);
      final r = run([imported(3750, date: d(10, 4))], [m]);
      expect(r.pairs, isEmpty);
    });

    test('sinais opostos (gasto × estorno) não formam par', () {
      final m = manual(5590, date: d(10, 8));
      final refund = imported(-5590, date: d(10, 8));
      expect(run([refund], [m]).pairs, isEmpty);
    });

    test('pagamento de fatura nunca concilia', () {
      final m = manual(150000, date: d(10, 5));
      final payment = imported(
        150000,
        date: d(10, 5),
        type: TransactionType.billPayment,
      );
      expect(run([payment], [m]).pairs, isEmpty);
    });
  });

  group('R11.3 par sugerido', () {
    test('até 3 dias de diferença com mesmo valor', () {
      final r = run(
        [imported(3750, date: d(10, 7))],
        [manual(3750, date: d(10, 4))],
      );
      expect(r.pairs.single.kind, PairKind.suggested);
      expect(r.pairs.single.dayDifference, 3);
    });

    test('4 dias de diferença não forma par', () {
      final r = run(
        [imported(3750, date: d(10, 8))],
        [manual(3750, date: d(10, 4))],
      );
      expect(r.pairs, isEmpty);
    });

    test('gorjeta de 10% (F02: R\$ 80 → R\$ 88) vira sugerido com + R\$ 8', () {
      final r = run(
        [imported(8800, date: d(10, 12))],
        [manual(8000, date: d(10, 12))],
      );
      expect(r.pairs.single.kind, PairKind.suggested);
      expect(r.pairs.single.spendDifferenceCents, 800);
    });

    test('tolerância mínima de R\$ 5 vale para valores pequenos', () {
      final ok = run(
        [imported(2500, date: d(10, 10))],
        [manual(2000, date: d(10, 10))],
      );
      expect(ok.pairs, hasLength(1));
      final tooFar = run(
        [imported(2501, date: d(10, 10))],
        [manual(2000, date: d(10, 10))],
      );
      expect(tooFar.pairs, isEmpty);
    });

    test('acima de 10% e de R\$ 5 não forma par', () {
      final r = run(
        [imported(11001, date: d(10, 10))],
        [manual(10000, date: d(10, 10))],
      );
      expect(r.pairs, isEmpty);
    });

    test('a diferença pode ser para menos (desconto)', () {
      final r = run(
        [imported(7600, date: d(10, 10))],
        [manual(8000, date: d(10, 10))],
      );
      expect(r.pairs.single.spendDifferenceCents, -400);
    });
  });

  group('R11.4 desempate e um-para-um', () {
    test('vence a menor diferença de data', () {
      final far = manual(3750, date: d(10, 2), id: 'far');
      final near = manual(3750, date: d(10, 3), id: 'near');
      final r = run([imported(3750, date: d(10, 4))], [far, near]);
      expect(r.pairs.single.manual.id, 'near');
    });

    test('depois a menor diferença de valor', () {
      final a = manual(3000, date: d(10, 4), id: 'a');
      final b = manual(3600, date: d(10, 4), id: 'b');
      final r = run([imported(3750, date: d(10, 4))], [a, b]);
      expect(r.pairs.single.manual.id, 'b');
    });

    test('depois o manual mais antigo', () {
      final newer = manual(
        3750,
        date: d(10, 4),
        id: 'newer',
        createdAt: DateTime.utc(2026, 10, 4, 20),
      );
      final older = manual(
        3750,
        date: d(10, 4),
        id: 'older',
        createdAt: DateTime.utc(2026, 10, 4, 18),
      );
      final r = run([imported(3750, date: d(10, 4))], [newer, older]);
      expect(r.pairs.single.manual.id, 'older');
    });

    test('dois ingressos iguais no mesmo dia formam dois pares', () {
      final r = run(
        [imported(3000, date: d(10, 4)), imported(3000, date: d(10, 4))],
        [manual(3000, date: d(10, 4)), manual(3000, date: d(10, 4))],
      );
      expect(r.automaticPairs, hasLength(2));
      expect(r.pairs.map((p) => p.manual.id).toSet(), hasLength(2));
      expect(r.pairs.map((p) => p.imported.id).toSet(), hasLength(2));
    });

    test('par exato não é roubado por um sugerido', () {
      final exact = manual(3750, date: d(10, 4), id: 'exact');
      final tip = manual(3500, date: d(10, 4), id: 'tip');
      final r = run([imported(3750, date: d(10, 4), id: 'x')], [tip, exact]);
      expect(r.pairs.single.manual.id, 'exact');
      expect(r.notFound.single.id, 'tip');
    });
  });

  group('R11.5 parcelas', () {
    test('parcela n/N casa com n/N', () {
      final m = manual(12000, date: d(10, 15), installment: Installment(1, 10));
      final r = run(
        [imported(12000, date: d(10, 15), installment: Installment(1, 10))],
        [m],
      );
      expect(r.pairs.single.kind, PairKind.automatic);
    });

    test('parcelas de número diferente não casam', () {
      final m = manual(12000, date: d(10, 15), installment: Installment(2, 10));
      final r = run(
        [imported(12000, date: d(10, 15), installment: Installment(1, 10))],
        [m],
      );
      expect(r.pairs, isEmpty);
    });

    test('parcela 2/10 casa pela data esperada (compra + 1 mês)', () {
      final m = manual(12000, date: d(9, 15), installment: Installment(2, 10));
      final r = run(
        [imported(12000, date: d(10, 15), installment: Installment(2, 10))],
        [m],
      );
      expect(r.pairs.single.kind, PairKind.automatic);
    });

    test('lançado à vista, veio parcelado: sugerido com aviso', () {
      final m = manual(120000, date: d(10, 15));
      final r = run(
        [imported(12000, date: d(10, 15), installment: Installment(1, 10))],
        [m],
      );
      final pair = r.pairs.single;
      expect(pair.kind, PairKind.suggested);
      expect(pair.warning, PairWarning.launchedLumpSumCameInInstallments);
      expect(installmentsInWarning(pair), 10);
      expect(pair.spendDifferenceCents, 0);
    });

    test('lançado parcelado, veio à vista: sugerido e grupo superado', () {
      final m = manual(
        12000,
        date: d(10, 15),
        installment: Installment(1, 10),
        groupId: 'g1',
      );
      final r = run([imported(120000, date: d(10, 15))], [m]);
      final pair = r.pairs.single;
      expect(pair.warning, PairWarning.launchedInInstallmentsCameLumpSum);
      expect(supersededInstallmentGroup(pair), 'g1');
    });

    test('parcela futura do grupo não vira "Não encontrado"', () {
      final parcel3 = manual(
        12000,
        date: d(10, 15),
        installment: Installment(3, 10),
      );
      final r = run([], [parcel3]);
      expect(r.stillAwaiting.single.id, parcel3.id);
      expect(r.notFound, isEmpty);
    });
  });

  group('R11.8 manual sem par', () {
    test('depois do fim do período continua aguardando (F03)', () {
      final shoes = manual(30000, date: d(10, 28), category: shopping);
      final r = run([], [shoes]);
      expect(r.stillAwaiting.single.id, shoes.id);
    });

    test('dentro do período vira "Não encontrado" (F05)', () {
      final cancelled = manual(15000, date: d(10, 10), category: shopping);
      final r = run([], [cancelled]);
      expect(r.notFound.single.id, cancelled.id);
    });

    test('antes do início do período fica intocado', () {
      final old = manual(1000, date: d(9, 20));
      final r = run([], [old]);
      expect(r.untouched.single.id, old.id);
      expect(r.notFound, isEmpty);
      expect(r.stillAwaiting, isEmpty);
    });

    test('"Não encontrado" de lote anterior ainda pode receber par', () {
      final m = manual(
        3750,
        date: d(10, 4),
        status: ReconciliationStatus.notFound,
      );
      final r = run([imported(3750, date: d(10, 4))], [m]);
      expect(r.pairs, hasLength(1));
    });
  });

  group('R11.9 não lançado', () {
    test('R11.9 é compra ou Pix a terceiros de categoria acompanhada', () {
      bool check(
        TransactionType type,
        String? category, {
        bool ownTransfer = false,
      }) => isTrackedSpending(type, category, {
        'lazer',
      }, ownTransfer: ownTransfer);
      const pix = TransactionType.transferOut;
      expect(check(pix, 'lazer'), isTrue);
      expect(check(pix, 'transporte'), isFalse);
      expect(check(pix, null), isFalse);
      expect(check(pix, 'lazer', ownTransfer: true), isFalse);
      expect(check(TransactionType.transferIn, 'lazer'), isFalse);
      expect(check(TransactionType.billPayment, 'lazer'), isFalse);
      expect(check(TransactionType.refund, 'lazer'), isFalse);
      expect(check(TransactionType.purchase, 'lazer'), isTrue);
      expect(check(TransactionType.purchase, 'transporte'), isFalse);
      expect(check(TransactionType.purchase, null), isFalse);
      expect(check(TransactionType.income, 'lazer'), isFalse);
    });

    test('importado de categoria acompanhada sem par', () {
      final ifood = imported(4590, date: d(10, 9), category: restaurants);
      final uber = imported(1890, date: d(10, 10), category: transport);
      final r = run([ifood, uber], []);
      expect(r.notLaunched.single.id, ifood.id);
      expect(r.unmatchedImported, hasLength(2));
    });

    test('estorno não é "Não lançado"', () {
      final refund = imported(
        -5590,
        date: d(10, 8),
        category: leisure,
        type: TransactionType.refund,
      );
      expect(run([refund], []).notLaunched, isEmpty);
    });
  });

  group('R11.12 Carteira', () {
    test('manual sem conciliação nunca entra', () {
      final cash = manual(
        4500,
        date: d(10, 12),
        status: ReconciliationStatus.none,
      );
      final r = run([imported(4500, date: d(10, 12))], [cash]);
      expect(r.pairs, isEmpty);
      expect(r.notFound, isEmpty);
      expect(r.stillAwaiting, isEmpty);
    });

    test('manual já conciliado não entra de novo', () {
      final done = manual(
        4500,
        date: d(10, 12),
        status: ReconciliationStatus.reconciled,
      );
      expect(run([imported(4500, date: d(10, 12))], [done]).pairs, isEmpty);
    });
  });

  test('determinístico: a ordem de entrada não muda o resultado', () {
    final ms = [
      manual(3000, date: d(10, 4), id: 'a'),
      manual(3000, date: d(10, 5), id: 'b'),
      manual(3100, date: d(10, 4), id: 'c'),
    ];
    final is_ = [
      imported(3000, date: d(10, 4), id: 'x'),
      imported(3000, date: d(10, 5), id: 'y'),
    ];
    String key(ReconciliationResult r) =>
        (r.pairs.map((p) => '${p.manual.id}-${p.imported.id}').toList()..sort())
            .join(',');
    final forward = run(is_, ms);
    final backward = run(is_.reversed.toList(), ms.reversed.toList());
    expect(key(forward), key(backward));
    expect(key(forward), 'a-x,b-y');
  });

  group('evaluatePair reconstrói um par já gravado', () {
    test('R11.2 mesmo dia e valor é automático', () {
      final pair = evaluatePair(
        manual(3750, date: d(10, 4)),
        imported(3750, date: d(10, 4)),
      );
      expect(pair!.kind, PairKind.automatic);
      expect(pair.dayDifference, 0);
      expect(pair.spendDifferenceCents, 0);
    });

    test('R11.3 gorjeta vira sugerido com a diferença', () {
      final pair = evaluatePair(
        manual(8000, date: d(10, 12)),
        imported(8800, date: d(10, 13)),
      );
      expect(pair!.kind, PairKind.suggested);
      expect(pair.dayDifference, 1);
      expect(pair.spendDifferenceCents, 800);
    });

    test('R11.5 recupera o aviso de parcelamento', () {
      final pair = evaluatePair(
        manual(12000, date: d(10, 15), installment: Installment(1, 10)),
        imported(120000, date: d(10, 15)),
      );
      expect(pair!.warning, PairWarning.launchedInInstallmentsCameLumpSum);
    });

    test('R11.2 outra conta não forma par', () {
      expect(
        evaluatePair(
          manual(3750, date: d(10, 4)),
          imported(3750, date: d(10, 4), account: bbChecking),
        ),
        isNull,
      );
    });
  });
}
