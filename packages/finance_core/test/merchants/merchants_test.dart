import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

String categoryIdOf(SystemCategory c) => 'sys-${c.name}';

final systemRules = toMerchantRules(systemMerchantRules, categoryIdOf);

MerchantRule userRule(
  String pattern, {
  String? name,
  String? category,
  RuleMatchType type = RuleMatchType.contains,
  RuleOrigin origin = RuleOrigin.user,
  DateTime? createdAt,
}) => MerchantRule(
  id: 'u-$pattern-${createdAt?.millisecondsSinceEpoch ?? 0}',
  pattern: pattern,
  matchType: type,
  origin: origin,
  createdAt: createdAt ?? DateTime.utc(2026, 9),
  cleanName: name,
  categoryId: category,
);

void main() {
  group('R6.2 higienização', () {
    test('normaliza: maiúsculas, sem acento, espaços', () {
      expect(normalizeDescription('  Padaria   São João '), 'PADARIA SAO JOAO');
    });

    test('remove prefixos de adquirentes', () {
      for (final input in [
        'PAG*BARDOZE',
        'IFD*BARDOZE',
        'MP*BARDOZE',
        'MERCADOPAGO*BARDOZE',
        'PG *BARDOZE',
        'SUMUP *BARDOZE',
        'PICPAY*BARDOZE',
      ]) {
        expect(merchantCore(input), 'BARDOZE', reason: input);
      }
    });

    test('remove marcador de parcela', () {
      expect(merchantCore('Magazineluiza - Parcela 3/10'), 'MAGAZINELUIZA');
      expect(merchantCore('MAGAZINELUIZA*3/10'), 'MAGAZINELUIZA');
    });

    test('remove cidade e UF do fim', () {
      expect(merchantCore('PADARIA REAL SAO PAULO SP'), 'PADARIA REAL');
      expect(merchantCore('POSTO BOM CURITIBA PR BRA'), 'POSTO BOM');
      expect(merchantCore('BAR DO ZE SP'), 'BAR DO ZE');
    });

    test('nunca apaga a única palavra', () {
      expect(merchantCore('SP'), 'SP');
    });

    test('Title Case com preposições minúsculas', () {
      expect(toTitleCase('JOSE DA SILVA'), 'Jose da Silva');
      expect(toTitleCase('DO CENTRO'), 'Do Centro');
    });

    test('PAG*JoseDaSilva vira nome limpo sem prefixo', () {
      expect(
        resolveMerchant('PAG*JOSE DA SILVA', []).cleanName,
        'Jose da Silva',
      );
    });
  });

  group('R6.2 / R7.1 regras', () {
    test('regra de sistema dá nome e categoria (IFD*IFOOD → iFood)', () {
      final r = resolveMerchant('IFD*IFOOD', systemRules);
      expect(r.cleanName, 'iFood');
      expect(r.categoryId, 'sys-restaurants');
    });

    test('prioridade desempata sobreposição (Uber Eats × Uber)', () {
      expect(resolveMerchant('UBER EATS', systemRules).cleanName, 'Uber Eats');
      expect(
        resolveMerchant('UBER *TRIP HELP.UBER.COM', systemRules).categoryId,
        'sys-transport',
      );
    });

    test('sem regra: sem categoria', () {
      final r = resolveMerchant('LOJA DESCONHECIDA', systemRules);
      expect(r.categoryId, isNull);
      expect(r.cleanName, 'Loja Desconhecida');
    });

    test('R7.3 regra do usuário vence a de sistema', () {
      final mine = userRule('UBER', name: 'Uber (trabalho)', category: 'c-x');
      final r = resolveMerchant('UBER *TRIP', [...systemRules, mine]);
      expect(r.cleanName, 'Uber (trabalho)');
      expect(r.categoryId, 'c-x');
      expect(r.categoryRuleId, mine.id);
    });

    test('regra aprendida também vence a de sistema', () {
      final learned = userRule(
        'PAG*BARDOZE',
        name: 'Bar do Zé',
        category: 'c-lazer',
        type: RuleMatchType.exact,
        origin: RuleOrigin.learned,
      );
      final r = resolveMerchant('PAG*BARDOZE', [...systemRules, learned]);
      expect(r.cleanName, 'Bar do Zé');
      expect(r.categoryId, 'c-lazer');
    });

    test('regra só de categoria deixa o nome seguir a ordem', () {
      final onlyCategory = userRule('IFOOD', category: 'c-mercado');
      final r = resolveMerchant('IFD*IFOOD', [...systemRules, onlyCategory]);
      expect(r.cleanName, 'iFood');
      expect(r.categoryId, 'c-mercado');
    });

    test('entre regras do usuário, a mais nova vence', () {
      final old = userRule(
        'UBER',
        category: 'c-old',
        createdAt: DateTime.utc(2026, 1),
      );
      final recent = userRule(
        'UBER',
        category: 'c-new',
        createdAt: DateTime.utc(2026, 9),
      );
      expect(resolveMerchant('UBER', [old, recent]).categoryId, 'c-new');
    });

    test('R9.8 manual digitado também passa pelas regras', () {
      expect(
        resolveMerchant('ifood', systemRules).categoryId,
        'sys-restaurants',
      );
    });
  });

  group('R7.2 aplicar para outros', () {
    const target = RecategorizationTarget(
      id: 't',
      cleanDescription: 'Uber',
      originalDescription: 'UBER *TRIP HELP.UBER.COM',
      status: RecordStatus.confirmed,
    );
    const others = [
      RecategorizationTarget(
        id: 'old1',
        cleanDescription: 'Uber',
        status: RecordStatus.confirmed,
      ),
      RecategorizationTarget(
        id: 'old2',
        cleanDescription: 'UBER',
        status: RecordStatus.confirmed,
      ),
      RecategorizationTarget(
        id: 'other',
        cleanDescription: '99',
        status: RecordStatus.confirmed,
      ),
    ];

    test('Só este: muda um, sem regra', () {
      final plan = planRecategorization(
        target: target,
        scope: ApplyScope.onlyThis,
        others: others,
      );
      expect(plan.transactionIds, {'t'});
      expect(plan.rule, isNull);
    });

    test('Este e os próximos: cria regra, não mexe nos confirmados', () {
      final plan = planRecategorization(
        target: target,
        scope: ApplyScope.thisAndFuture,
        others: others,
        newCategoryId: 'c-viagem',
      );
      expect(plan.transactionIds, {'t'});
      expect(plan.rule!.categoryId, 'c-viagem');
      expect(plan.rule!.pattern, 'UBER *TRIP HELP.UBER.COM');
    });

    test('Todos: cria regra e muda os confirmados de mesma descrição', () {
      final plan = planRecategorization(
        target: target,
        scope: ApplyScope.all,
        others: others,
      );
      expect(plan.transactionIds, {'t', 'old1', 'old2'});
      expect(countAffectedByAll(target, others), 3);
    });

    test('no wizard, também aplica aos itens do mesmo lote', () {
      const inBatch = RecategorizationTarget(
        id: 'b1',
        cleanDescription: 'Uber',
        status: RecordStatus.staging,
        batchId: 'lote',
      );
      const sibling = RecategorizationTarget(
        id: 'b2',
        cleanDescription: 'Uber',
        status: RecordStatus.staging,
        batchId: 'lote',
      );
      final plan = planRecategorization(
        target: inBatch,
        scope: ApplyScope.thisAndFuture,
        others: [sibling, ...others],
      );
      expect(plan.transactionIds, {'b1', 'b2'});
    });
  });
}
