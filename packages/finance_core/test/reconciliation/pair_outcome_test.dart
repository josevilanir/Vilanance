import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

import '../support/builders.dart';

ReconciliationPair pairOf(ManualEntry m, ImportedEntry i) => reconcile(
  imported: [i],
  manuals: [m],
  period: octoberStatement,
  trackedCategoryIds: tracked,
).pairs.single;

void main() {
  test('R11.6 descrição, categoria e observação vêm do manual', () {
    final m = manual(
      8000,
      date: d(10, 12),
      description: 'Bar do Zé',
      note: 'aniversário',
      id: 'm',
    );
    final merged = mergePair(
      pairOf(m, imported(8800, date: d(10, 12), description: 'PAG*BARDOZE')),
    );
    expect(merged.manualId, 'm');
    expect(merged.cleanDescription, 'Bar do Zé');
    expect(merged.categoryId, leisure);
    expect(merged.note, 'aniversário');
    expect(merged.kind, PairKind.suggested);
  });

  test('R11.7 resume os ajustes de valor', () {
    final pairs = [
      pairOf(manual(8000, date: d(10, 12)), imported(8800, date: d(10, 12))),
      pairOf(manual(3000, date: d(10, 4)), imported(3000, date: d(10, 4))),
      pairOf(manual(5000, date: d(10, 6)), imported(4750, date: d(10, 6))),
    ];
    final adj = summarizeAdjustments(pairs);
    expect(adj.count, 2);
    expect(adj.totalCents, 800 - 250);
  });

  group('R7.5 regra aprendida', () {
    test('cria descrição original → nome e categoria do manual', () {
      final pair = pairOf(
        manual(8000, date: d(10, 12), description: 'Bar do Zé'),
        imported(8800, date: d(10, 12), description: 'PAG*BARDOZE'),
      );
      final rule = proposeLearnedRules([pair], const []).single;
      expect(rule.pattern, 'PAG*BARDOZE');
      expect(rule.matchType, RuleMatchType.exact);
      expect(rule.origin, RuleOrigin.learned);
      expect(rule.cleanName, 'Bar do Zé');
      expect(rule.categoryId, leisure);
    });

    test('não cria se uma regra do usuário já cobre', () {
      final pair = pairOf(
        manual(8000, date: d(10, 12)),
        imported(8800, date: d(10, 12), description: 'PAG*BARDOZE'),
      );
      final existing = MerchantRule(
        id: 'r1',
        pattern: 'BARDOZE',
        matchType: RuleMatchType.contains,
        origin: RuleOrigin.user,
        createdAt: d(9, 1),
      );
      expect(proposeLearnedRules([pair], [existing]), isEmpty);
    });

    test('R7.5 a regra aprendida de uma compra do BB vale na seguinte', () {
      final pair = pairOf(
        manual(8000, date: d(10, 12), description: 'Bar do Zé'),
        imported(
          8000,
          date: d(10, 12),
          description: 'Compra com Cartão - 12/10 20:15 BARDOZE',
        ),
      );
      final rule = proposeLearnedRules([pair], const []).single;
      final learned = MerchantRule(
        id: 'r1',
        pattern: rule.pattern,
        matchType: rule.matchType,
        origin: rule.origin,
        cleanName: rule.cleanName,
        createdAt: d(10, 13),
      );
      expect(
        resolveMerchant('Compra com Cartão - 19/10 21:40 BARDOZE', [
          learned,
        ]).cleanName,
        'Bar do Zé',
      );
    });

    test('uma regra só por estabelecimento', () {
      final pairs = [
        pairOf(
          manual(3000, date: d(10, 4)),
          imported(3000, date: d(10, 4), description: 'CINEMARK'),
        ),
        pairOf(
          manual(3000, date: d(10, 11)),
          imported(3000, date: d(10, 11), description: 'Cinemark'),
        ),
      ];
      expect(proposeLearnedRules(pairs, const []), hasLength(1));
    });
  });

  group('R11.10 separar', () {
    test('manual dentro do período volta como "Não encontrado"', () {
      final m = manual(8000, date: d(10, 12));
      expect(
        statusAfterUnpair(m, octoberStatement),
        ReconciliationStatus.notFound,
      );
    });

    test('manual depois do período volta a aguardar', () {
      final m = manual(8000, date: d(10, 28));
      expect(
        statusAfterUnpair(m, octoberStatement),
        ReconciliationStatus.awaiting,
      );
    });
  });

  group('R11.8 unpairedOutcome', () {
    test('dentro do período vira "Não encontrado"', () {
      expect(
        unpairedOutcome(manual(8000, date: d(10, 12)), octoberStatement),
        ReconciliationStatus.notFound,
      );
    });

    test('depois do fim do período continua aguardando', () {
      expect(
        unpairedOutcome(manual(8000, date: d(10, 28)), octoberStatement),
        ReconciliationStatus.awaiting,
      );
    });

    test('antes do início do período fica intocado', () {
      expect(
        unpairedOutcome(manual(8000, date: d(9, 20)), octoberStatement),
        isNull,
      );
    });

    test('parcela usa a data esperada (compra + n − 1 meses)', () {
      final second = manual(
        12000,
        date: d(9, 15),
        installment: Installment(2, 10),
      );
      expect(
        unpairedOutcome(second, octoberStatement),
        ReconciliationStatus.notFound,
      );
    });
  });
}
