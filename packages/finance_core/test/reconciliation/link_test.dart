import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

import '../support/builders.dart';

void main() {
  group('R11.13 vincular', () {
    test('une valor fora da tolerância da R11.3 e guarda a diferença', () {
      final m = manual(8000, date: d(10, 12));
      final i = imported(12000, date: d(10, 12));
      expect(evaluatePair(m, i), isNull);
      final pair = linkPair(m, i)!;
      expect(pair.kind, PairKind.linked);
      expect(pair.spendDifferenceCents, 4000);
      expect(pair.manual.id, m.id);
      expect(pair.imported.id, i.id);
    });

    test('une data fora da tolerância e guarda a distância em dias', () {
      final m = manual(3750, date: d(10, 4));
      final i = imported(3750, date: d(10, 20));
      expect(evaluatePair(m, i), isNull);
      final pair = linkPair(m, i)!;
      expect(pair.kind, PairKind.linked);
      expect(pair.dayDifference, 16);
      expect(pair.spendDifferenceCents, 0);
    });

    test('mesma data e mesmo valor também é vínculo, nunca automático', () {
      final pair = linkPair(
        manual(3750, date: d(10, 4)),
        imported(3750, date: d(10, 4)),
      )!;
      expect(pair.kind, PairKind.linked);
    });

    test('valor menor que o lançado dá diferença negativa', () {
      final pair = linkPair(
        manual(8000, date: d(10, 12)),
        imported(2000, date: d(10, 12)),
      )!;
      expect(pair.spendDifferenceCents, -6000);
    });

    test('sinal oposto não vincula', () {
      final m = manual(5590, date: d(10, 8));
      final refund = imported(-5590, date: d(10, 8));
      expect(linkPair(m, refund), isNull);
    });

    test('conta diferente não vincula', () {
      final m = manual(3750, date: d(10, 4), account: bbChecking);
      final i = imported(3750, date: d(10, 4));
      expect(linkPair(m, i), isNull);
    });

    test('pagamento de fatura não vincula', () {
      final m = manual(150000, date: d(10, 5));
      final payment = imported(
        150000,
        date: d(10, 5),
        type: TransactionType.billPayment,
      );
      expect(linkPair(m, payment), isNull);
    });

    test('parcelas incompatíveis não vinculam', () {
      final m = manual(10000, date: d(10, 4), installment: Installment(2, 6));
      final other = imported(
        10000,
        date: d(10, 4),
        installment: Installment(3, 6),
      );
      expect(linkPair(m, other), isNull);
    });

    test('à vista vinculado a parcela que não é a primeira não vincula', () {
      final m = manual(30000, date: d(10, 4));
      final i = imported(10000, date: d(10, 4), installment: Installment(2, 3));
      expect(linkPair(m, i), isNull);
    });

    test('parcela n/N com parcela n/N vincula sem aviso', () {
      final pair = linkPair(
        manual(10000, date: d(10, 4), installment: Installment(2, 6)),
        imported(10500, date: d(10, 20), installment: Installment(2, 6)),
      )!;
      expect(pair.warning, isNull);
      expect(pair.spendDifferenceCents, 500);
    });

    test('lançado à vista, veio parcelado: preserva o aviso e o total', () {
      final pair = linkPair(
        manual(30000, date: d(10, 4)),
        imported(10000, date: d(10, 20), installment: Installment(1, 3)),
      )!;
      expect(pair.kind, PairKind.linked);
      expect(pair.warning, PairWarning.launchedLumpSumCameInInstallments);
      expect(pair.spendDifferenceCents, 0);
      expect(installmentsInWarning(pair), 3);
    });

    test('lançado parcelado, veio à vista: preserva o aviso e o grupo', () {
      final pair = linkPair(
        manual(
          10000,
          date: d(10, 4),
          installment: Installment(1, 3),
          groupId: 'g1',
        ),
        imported(35000, date: d(10, 20)),
      )!;
      expect(pair.kind, PairKind.linked);
      expect(pair.warning, PairWarning.launchedInInstallmentsCameLumpSum);
      expect(pair.spendDifferenceCents, 5000);
      expect(supersededInstallmentGroup(pair), 'g1');
    });
  });

  group('R11.13 parcelas além da primeira', () {
    test('parcela 2/3 lançada não vincula a compra à vista', () {
      final m = manual(
        10000,
        date: d(10, 4),
        installment: Installment(2, 3),
        groupId: 'g1',
      );
      expect(linkPair(m, imported(10000, date: d(10, 4))), isNull);
    });

    test('a distância conta da data esperada da parcela', () {
      final pair = linkPair(
        manual(
          10000,
          date: d(9, 4),
          installment: Installment(2, 3),
          groupId: 'g1',
        ),
        imported(10000, date: d(10, 9), installment: Installment(2, 3)),
      )!;
      expect(pair.dayDifference, 5);
    });
  });

  group('R11.13 candidatos', () {
    test('ordena pela menor diferença de data e depois de valor', () {
      final m = manual(5000, date: d(10, 10));
      final far = imported(5000, date: d(10, 20), id: 'far');
      final nearDear = imported(9000, date: d(10, 11), id: 'near-dear');
      final nearCheap = imported(5100, date: d(10, 9), id: 'near-cheap');
      final same = imported(9900, date: d(10, 10), id: 'same');

      final ids = linkCandidates(m, [
        far,
        nearDear,
        nearCheap,
        same,
      ]).map((p) => p.imported.id);

      expect(ids, ['same', 'near-cheap', 'near-dear', 'far']);
    });

    test('empate de data e valor segue a ordem recebida', () {
      final m = manual(5000, date: d(10, 10));
      final received = [for (var n = 0; n < 100; n++) 'i$n'];
      final ids = linkCandidates(m, [
        for (final id in received) imported(5000, date: d(10, 11), id: id),
      ]).map((p) => p.imported.id);
      expect(ids, received);
    });

    test('descarta o que não pode formar par e marca todos como vínculo', () {
      final m = manual(5000, date: d(10, 10));
      final ok = imported(5000, date: d(10, 30), id: 'ok');
      final otherAccount = imported(
        5000,
        date: d(10, 10),
        account: bbChecking,
        id: 'other-account',
      );
      final refund = imported(-5000, date: d(10, 10), id: 'refund');
      final payment = imported(
        5000,
        date: d(10, 10),
        type: TransactionType.billPayment,
        id: 'payment',
      );

      final candidates = linkCandidates(m, [otherAccount, refund, payment, ok]);

      expect(candidates.map((p) => p.imported.id), ['ok']);
      expect(candidates.single.kind, PairKind.linked);
    });

    test('lista vazia quando nenhum importado serve', () {
      final m = manual(5000, date: d(10, 10));
      expect(linkCandidates(m, const []), isEmpty);
    });
  });

  group('R11.13 e a conciliação', () {
    test('reconcile nunca produz vínculo', () {
      final result = reconcile(
        imported: [
          imported(3750, date: d(10, 4)),
          imported(3800, date: d(10, 6)),
          imported(12000, date: d(10, 20)),
        ],
        manuals: [
          manual(3750, date: d(10, 4)),
          manual(3700, date: d(10, 5)),
          manual(8000, date: d(10, 20)),
        ],
        period: octoberStatement,
        trackedCategoryIds: tracked,
      );
      expect(result.pairs, hasLength(2));
      expect(result.pairs.map((p) => p.kind), isNot(contains(PairKind.linked)));
      expect(result.notFound.single.amountCents, -8000);
      expect(result.unmatchedImported.single.amountCents, -12000);
    });

    test('R7.5 vínculo não gera regra aprendida', () {
      final linked = linkPair(
        manual(8000, date: d(10, 12), description: 'Cinema'),
        imported(12000, date: d(10, 20), description: 'CINEMARK 123'),
      )!;
      expect(proposeLearnedRules([linked], const []), isEmpty);
    });

    test(
      'R7.5 só o vínculo fica de fora quando vem junto com outros pares',
      () {
        final linked = linkPair(
          manual(8000, date: d(10, 12), description: 'Cinema'),
          imported(12000, date: d(10, 20), description: 'CINEMARK 123'),
        )!;
        final suggested = evaluatePair(
          manual(3750, date: d(10, 4), description: 'Padaria'),
          imported(3750, date: d(10, 5), description: 'PADARIA SOL'),
        )!;
        final proposals = proposeLearnedRules([linked, suggested], const []);
        expect(proposals.map((r) => r.cleanName), ['Padaria']);
      },
    );

    test('R11.6 unir um vínculo mantém o tipo do par', () {
      final linked = linkPair(
        manual(8000, date: d(10, 12), description: 'Cinema'),
        imported(12000, date: d(10, 20)),
      )!;
      final merged = mergePair(linked);
      expect(merged.kind, PairKind.linked);
      expect(merged.cleanDescription, 'Cinema');
    });

    test('R11.7 a diferença do vínculo entra no ajuste de valor', () {
      final linked = linkPair(
        manual(8000, date: d(10, 12)),
        imported(12000, date: d(10, 20)),
      )!;
      final adjustments = summarizeAdjustments([linked]);
      expect(adjustments.count, 1);
      expect(adjustments.totalCents, 4000);
    });
  });
}
