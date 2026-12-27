import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

import '../support/builders.dart';

final posted = DateTime.utc(2026, 10, 10, 12);

NoticeStamp stamp({
  String key = 'k1',
  String package = 'com.nu.production',
  String fingerprint = 'abc',
  Duration after = Duration.zero,
}) => NoticeStamp(
  noticeKey: key,
  package: package,
  fingerprint: fingerprint,
  postedAt: posted.add(after),
);

SuggestionAccount account(
  String id, {
  AccountKind kind = AccountKind.creditCard,
  Institution institution = Institution.nubank,
  bool archived = false,
}) => SuggestionAccount(
  id: id,
  kind: kind,
  institution: institution,
  archived: archived,
);

String? pick(
  List<SuggestionAccount> accounts, {
  NoticeAccountType type = NoticeAccountType.card,
  Institution institution = Institution.nubank,
}) => suggestionAccountId(
  institution: institution,
  type: type,
  accounts: accounts,
);

SuggestedPurchase purchase(
  int cents, {
  String id = 's1',
  String? accountId = nubankCard,
  DateTime? date,
  int installments = 1,
}) => SuggestedPurchase(
  id: id,
  accountId: accountId,
  date: date ?? d(10, 10),
  amountCents: cents,
  installments: installments,
);

LaunchedEntry launched(
  int cents, {
  String id = 'e1',
  String accountId = nubankCard,
  DateTime? date,
  Installment? installment,
  String? reconciledWithId,
}) => LaunchedEntry(
  id: id,
  accountId: accountId,
  date: date ?? d(10, 10),
  amountCents: -cents,
  installment: installment,
  reconciledWithId: reconciledWithId,
);

void main() {
  group('R14.4 aviso repetido', () {
    bool repeated(NoticeStamp notice) => isRepeatedNotice(notice, [stamp()]);

    test('R14.4 mesma chave e horário é repetido', () {
      expect(repeated(stamp(fingerprint: 'outro')), isTrue);
    });

    test('R14.4 mesmo texto 4 min 59 s depois ou antes é repetido', () {
      const gap = Duration(minutes: 4, seconds: 59);
      expect(repeated(stamp(key: 'k2', after: gap)), isTrue);
      expect(repeated(stamp(key: 'k2', after: -gap)), isTrue);
    });

    test('R14.4 exatos 5 min é repetido', () {
      expect(
        repeated(stamp(key: 'k2', after: const Duration(minutes: 5))),
        isTrue,
      );
    });

    test('R14.4 mesmo texto 5 min 1 s depois ou antes não é repetido', () {
      const gap = Duration(minutes: 5, seconds: 1);
      expect(repeated(stamp(key: 'k2', after: gap)), isFalse);
      expect(repeated(stamp(key: 'k2', after: -gap)), isFalse);
    });

    test('R14.4 outro texto não é repetido', () {
      expect(repeated(stamp(key: 'k2', fingerprint: 'def')), isFalse);
    });

    test('R14.4 outro pacote não é repetido', () {
      expect(repeated(stamp(key: 'k2', package: 'br.com.bb.android')), isFalse);
    });
  });

  group('R14.3 conta da sugestão', () {
    test('R14.3 uma candidata do banco e do tipo é usada', () {
      final accounts = [
        account('cartao'),
        account('corrente', kind: AccountKind.checking),
        account('bb', institution: Institution.bancoDoBrasil),
      ];
      expect(pick(accounts), 'cartao');
      expect(pick(accounts, type: NoticeAccountType.checking), 'corrente');
    });

    test('R14.3 nenhuma candidata fica sem conta', () {
      expect(pick([account('corrente', kind: AccountKind.checking)]), isNull);
    });

    test('R14.3 várias candidatas ficam sem conta', () {
      expect(pick([account('a'), account('b')]), isNull);
    });

    test('R14.3 tipo em aberto serve cartão ou conta do banco', () {
      const open = NoticeAccountType.open;
      final checking = account('corrente', kind: AccountKind.checking);
      expect(pick([checking], type: open), 'corrente');
      expect(pick([account('cartao')], type: open), 'cartao');
      expect(pick([account('cartao'), checking], type: open), isNull);
    });

    test('R14.3 arquivada fica fora', () {
      expect(pick([account('a'), account('b', archived: true)]), 'a');
      expect(pick([account('b', archived: true)]), isNull);
    });

    test('R14.3 Carteira nunca é candidata', () {
      final purse = account(wallet, kind: AccountKind.wallet);
      for (final type in NoticeAccountType.values) {
        expect(pick([purse], type: type), isNull);
      }
    });
  });

  group('R14.7 parece já lançado', () {
    test('R14.7 até 3 dias de diferença, antes ou depois', () {
      for (final day in [7, 13]) {
        expect(
          alreadyLaunched([purchase(1000)], [launched(1000, date: d(10, day))]),
          {'s1'},
        );
      }
      for (final day in [6, 14]) {
        expect(
          alreadyLaunched([purchase(1000)], [launched(1000, date: d(10, day))]),
          isEmpty,
        );
      }
    });

    test('R14.7 só a mesma conta e nunca sugestão sem conta', () {
      expect(
        alreadyLaunched(
          [purchase(1000)],
          [launched(1000, accountId: bbChecking)],
        ),
        isEmpty,
      );
      expect(
        alreadyLaunched([purchase(1000, accountId: null)], [launched(1000)]),
        isEmpty,
      );
    });

    test('R14.7 valor igual, e só de saída', () {
      expect(alreadyLaunched([purchase(1000)], [launched(1001)]), isEmpty);
      expect(alreadyLaunched([purchase(1000)], [launched(-1000)]), isEmpty);
    });

    test('R14.7 parcelada bate com a 1ª parcela vezes o número delas', () {
      final suggestion = [purchase(10000, installments: 3)];
      final first = launched(3334, installment: Installment(1, 3));
      expect(alreadyLaunched(suggestion, [first]), {'s1'});
    });

    test('R14.7 parcela do importado, sem a sobra do arredondamento', () {
      final suggestion = [purchase(10000, installments: 3)];
      final first = launched(3333, installment: Installment(1, 3));
      expect(alreadyLaunched(suggestion, [first]), {'s1'});
    });

    test('R14.7 só a sobra do arredondamento é tolerada', () {
      final twelve = [purchase(10000, installments: 12)];
      final withRemainder = launched(837, installment: Installment(1, 12));
      expect(alreadyLaunched(twelve, [withRemainder]), {'s1'});
      final three = [purchase(30000, installments: 3)];
      final other = launched(10002, installment: Installment(1, 3));
      expect(alreadyLaunched(three, [other]), isEmpty);
    });

    test('R14.7 outra parcela, outro número ou valor distante não batem', () {
      final suggestion = [purchase(30000, installments: 3)];
      for (final entry in [
        launched(10000, installment: Installment(2, 3)),
        launched(7500, installment: Installment(1, 4)),
        launched(12000, installment: Installment(1, 3)),
      ]) {
        expect(alreadyLaunched(suggestion, [entry]), isEmpty);
      }
    });

    test('R14.7 parcelada contra lançado à vista compara o total', () {
      final suggestion = [purchase(30000, installments: 3)];
      expect(alreadyLaunched(suggestion, [launched(30000)]), {'s1'});
      expect(alreadyLaunched(suggestion, [launched(10000)]), isEmpty);
    });

    test('R14.7 à vista contra lançado parcelado compara o total', () {
      final first = launched(10000, installment: Installment(1, 3));
      expect(alreadyLaunched([purchase(30000)], [first]), {'s1'});
      expect(alreadyLaunched([purchase(10000)], [first]), isEmpty);
    });

    test('R14.7 dois cafés iguais e um lançado marcam um só', () {
      expect(
        alreadyLaunched(
          [
            purchase(800, id: 's1', date: d(10, 9)),
            purchase(800, id: 's2', date: d(10, 10)),
          ],
          [launched(800, date: d(10, 10))],
        ),
        {'s2'},
      );
    });

    test('R14.7 dois cafés iguais e dois lançados marcam os dois', () {
      expect(
        alreadyLaunched(
          [purchase(800, id: 's1'), purchase(800, id: 's2')],
          [launched(800, id: 'e1'), launched(800, id: 'e2')],
        ),
        {'s1', 's2'},
      );
    });

    test('R14.7 conciliado e o importado do par contam como um só', () {
      expect(
        alreadyLaunched(
          [purchase(800, id: 's1'), purchase(800, id: 's2')],
          [
            launched(800, id: 'manual', reconciledWithId: 'banco'),
            launched(800, id: 'banco'),
          ],
        ),
        {'s1'},
      );
    });

    test('R14.7 o par vale pelo valor do lançado ou pelo do banco', () {
      final pair = [
        launched(800, id: 'manual', reconciledWithId: 'banco'),
        launched(850, id: 'banco'),
      ];
      expect(alreadyLaunched([purchase(800)], pair), {'s1'});
      expect(alreadyLaunched([purchase(850)], pair), {'s1'});
    });
  });

  group('R14.8 o extrato vence', () {
    StatementCheck check(DateTime date, {String? accountId = nubankCard}) =>
        statementCheck(
          accountId: accountId,
          date: date,
          coveredUntilByAccount: {nubankCard: d(10, 25)},
        );

    test('R14.8 mais de 3 dias antes do fim da cobertura sai da fila', () {
      expect(check(d(10, 21)), StatementCheck.leaves);
      expect(check(d(9, 1)), StatementCheck.leaves);
    });

    test('R14.8 nos 3 últimos dias cobertos avisa', () {
      expect(check(d(10, 22)), StatementCheck.warns);
      expect(check(d(10, 25)), StatementCheck.warns);
    });

    test('R14.8 depois do fim da cobertura não avisa', () {
      expect(check(d(10, 26)), StatementCheck.clear);
    });

    test('R14.8 sem conta ou sem cobertura não sai', () {
      expect(check(d(9, 1), accountId: null), StatementCheck.clear);
      expect(check(d(9, 1), accountId: bbChecking), StatementCheck.clear);
    });
  });

  group('R14.10 retida pelo recebimento aberto', () {
    bool held(DateTime date, {String? accountId = nubankCard}) =>
        isHeldByOpenBatch(
          accountId: accountId,
          date: date,
          openPeriodEndByAccount: {nubankCard: d(10, 25)},
        );

    test('R14.10 até o fim do período do lote retém', () {
      expect(held(d(9, 1)), isTrue);
      expect(held(DateTime.utc(2026, 10, 25, 23, 59)), isTrue);
    });

    test('R14.10 depois do fim do período não retém', () {
      expect(held(d(10, 26)), isFalse);
    });

    test('R14.10 outra conta ou sem conta não retém', () {
      expect(held(d(10, 1), accountId: bbChecking), isFalse);
      expect(held(d(10, 1), accountId: null), isFalse);
    });
  });
}
