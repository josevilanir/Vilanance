import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

final sep = YearMonth(2026, 9);
final oct = YearMonth(2026, 10);

ShareEntry entry(
  String id,
  DateTime date,
  int amountCents,
  List<PersonShare> shares, {
  TransactionType type = TransactionType.purchase,
  RecordStatus record = RecordStatus.confirmed,
  ReconciliationStatus? reconciliation,
  bool ownTransfer = false,
  String? categoryId = 'compras',
  YearMonth? competence,
  String merchant = 'Loja',
}) => ShareEntry(
  LedgerEntry(
    id: id,
    accountId: 'nu',
    competence: competence ?? YearMonth.of(date),
    purchaseDate: date,
    amountCents: amountCents,
    type: type,
    origin: TransactionOrigin.imported,
    recordStatus: record,
    reconciliationStatus: reconciliation,
    categoryId: categoryId,
    merchant: merchant,
    ownTransfer: ownTransfer,
    othersCents: shares.fold(0, (t, s) => t + s.amountCents),
  ),
  shares,
);

List<LedgerEntry> ledger(Iterable<ShareEntry> entries) => [
  for (final e in entries) e.entry,
];

DateTime day(int d, [YearMonth? month]) =>
    DateTime.utc((month ?? oct).year, (month ?? oct).month, d);

PersonShare ana(int cents) => PersonShare('ana', cents);

PersonShare bia(int cents) => PersonShare('bia', cents);

PersonShare cai(int cents) => PersonShare('cai', cents);

Map<String, int> owed(Iterable<ShareEntry> entries) => owedByPerson(entries);

List<ShareEntry> afterWaive(
  String personId,
  List<ShareEntry> entries,
  Map<String, int> waived,
) => [
  for (final e in entries)
    if (waived.containsKey(e.entry.id))
      entry(e.entry.id, e.entry.purchaseDate, e.entry.amountCents, [
        for (final s in e.shares)
          if (s.personId != personId) s,
        if (waived[e.entry.id] != 0) PersonShare(personId, waived[e.entry.id]!),
      ], type: e.entry.type)
    else
      e,
];

void main() {
  group('R19.9 o que está em aberto', () {
    List<int> open(List<int> effects) =>
        sinceLastSettled(effects, (cents) => cents);

    test('R19.9 quem nunca zerou tem tudo em aberto', () {
      expect(open([4000, 1000, -2000]), [4000, 1000, -2000]);
    });

    test('R19.9 depois de quitar, só entra o que veio depois', () {
      expect(open([4000, 1000, -5000, 3000, -1000]), [3000, -1000]);
    });

    test('R19.9 vale o último ponto em que o saldo zerou', () {
      expect(open([4000, -4000, 2000, -2000, 700]), [700]);
    });

    test('R19.9 pagamento a mais segue na conta', () {
      expect(open([4000, -5000, 3000]), [4000, -5000, 3000]);
    });

    test('R19.9 quitado não deixa nada em aberto', () {
      expect(open([4000, -4000]), isEmpty);
      expect(open(const []), isEmpty);
    });
  });

  group('R19.1 divisão', () {
    test(
      'R19.1 divide igualmente e a sobra do arredondamento fica na dona',
      () {
        final shares = splitEqually(10000, ['ana', 'bia']);

        expect(shares, [ana(3333), bia(3333)]);
        final others = shares.fold<int>(0, (t, s) => t + s.amountCents);
        expect(10000 - others, 3334);
      },
    );

    test('R19.1 gasto negativo gera partes negativas e a soma é exata', () {
      final shares = splitEqually(-10000, ['ana', 'bia']);

      expect(shares, [ana(-3333), bia(-3333)]);
      final others = shares.fold<int>(0, (t, s) => t + s.amountCents);
      expect(-10000 - others, -3334);
    });

    test('R19.1 sem pessoas, ou com valor pequeno demais, não há partes', () {
      expect(splitEqually(10000, const []), isEmpty);
      expect(splitEqually(2, ['ana', 'bia']), isEmpty);
    });

    test('R19.1 pessoa repetida conta uma vez só', () {
      expect(splitEqually(9000, ['ana', 'ana']), [ana(4500)]);
    });

    test('R19.1 divisão válida: sinal do valor, sem zero, sem repetir', () {
      expect(isValidSplit(-10000, [ana(-3000), bia(-7000)]), isTrue);
      expect(isValidSplit(-10000, const []), isTrue);
      expect(isValidSplit(-10000, [ana(0)]), isFalse);
      expect(isValidSplit(-10000, [ana(3000)]), isFalse);
      expect(isValidSplit(10000, [ana(-3000)]), isFalse);
      expect(isValidSplit(-10000, [ana(-3000), ana(-1000)]), isFalse);
      expect(isValidSplit(-10000, [ana(-6000), bia(-4001)]), isFalse);
      expect(isValidSplit(0, [ana(1)]), isFalse);
    });
  });

  group('R19.3 saldo por competência', () {
    final nov = YearMonth(2026, 11);
    final entries = [
      entry('set', day(5, sep), -3000, [ana(-3000)]),
      entry('out', day(5), -5000, [ana(-2000), bia(-1000)]),
      entry('p2', day(5), -4000, [ana(-4000)], competence: nov),
    ];

    test('R19.3 separa até este mês e parcelas futuras pela competência', () {
      final balances = balancesByPerson(entries, currentMonth: oct);

      expect(
        balances['ana'],
        const PersonBalance(dueCents: 5000, futureCents: 4000),
      );
      expect(
        balances['bia'],
        const PersonBalance(dueCents: 1000, futureCents: 0),
      );
    });

    test('R19.3 o mês corrente é o parâmetro', () {
      expect(
        balancesByPerson(entries, currentMonth: sep)['ana'],
        const PersonBalance(dueCents: 3000, futureCents: 6000),
      );
      expect(
        balancesByPerson(entries, currentMonth: nov)['ana'],
        const PersonBalance(dueCents: 9000, futureCents: 0),
      );
    });

    test('R19.3 as duas partes somam a dívida', () {
      for (final month in [sep, oct, nov]) {
        final balances = balancesByPerson(entries, currentMonth: month);
        expect({
          for (final b in balances.entries) b.key: b.value.totalCents,
        }, owed(entries));
      }
    });

    test('R19.3 quem só tem parte futura aparece com zero até este mês', () {
      final only = balancesByPerson([entries.last], currentMonth: oct);

      expect(only['ana'], const PersonBalance(dueCents: 0, futureCents: 4000));
    });

    test('R19.3 o que não conta fica fora dos dois lados', () {
      final balances = balancesByPerson([
        entry('s', day(5), -100, [ana(-100)], record: RecordStatus.staging),
        entry(
          'c',
          day(5),
          -100,
          [ana(-100)],
          competence: nov,
          reconciliation: ReconciliationStatus.reconciled,
        ),
      ], currentMonth: oct);

      expect(balances, isEmpty);
    });

    test(
      'R19.4 pagamento e estorno contam no mês deles, sem compensar o futuro',
      () {
        final balances = balancesByPerson([
          ...entries,
          entry('pix', day(8), 5000, [ana(5000)], type: TransactionType.income),
          entry('estorno', day(9), 1000, [
            ana(1000),
          ], type: TransactionType.refund),
        ], currentMonth: oct);

        expect(
          balances['ana'],
          const PersonBalance(dueCents: -1000, futureCents: 4000),
        );
      },
    );
  });

  group('R19.3 dívida e quitação', () {
    for (final (due, future, hasDebt, isSettled) in [
      (-200, 200, true, false),
      (-300, 100, true, false),
      (100, -300, true, false),
      (-100, 0, false, false),
      (-100, -100, false, false),
      (0, 0, false, true),
    ]) {
      test('R19.3 $due agora e $future depois: dívida $hasDebt, quitada '
          '$isSettled', () {
        final balance = PersonBalance(dueCents: due, futureCents: future);

        expect(balance.hasDebt, hasDebt);
        expect(balance.isSettled, isSettled);
      });
    }
  });

  group('R19.2 só a parte da dona entra nos números', () {
    final split = entry('a', day(5), -10000, [ana(-4000)]);

    test('R19.2 gasto, categoria, conta e estabelecimento levam só a dona', () {
      final s = summarizeMonth(oct, ledger([split]));

      expect(s.spentCents, 6000);
      expect(s.spentIn('compras'), 6000);
      expect(s.spentByAccount['nu'], 6000);
      expect(s.spentByMerchant['Loja'], 6000);
      expect(s.othersSpentCents, 4000);
    });

    test('R19.2 compra inteira de terceiros não cria chave nos mapas', () {
      final whole = entry('b', day(6), -5000, [ana(-5000)]);

      final s = summarizeMonth(oct, ledger([whole]));

      expect(s.spentCents, 0);
      expect(s.spentByCategory, isEmpty);
      expect(s.spentByAccount, isEmpty);
      expect(s.spentByMerchant, isEmpty);
      expect(s.othersSpentCents, 5000);
    });

    test('R19.2 o teto olha o gasto da dona', () {
      final budget = Budget(
        id: 'b1',
        categoryId: 'compras',
        kind: BudgetKind.fixedAmount,
        amountCents: 5000,
        validFrom: oct,
      );
      final cheio = entry('c', day(5), -10000, const []);

      BudgetEvaluation evaluate(ShareEntry e) => evaluateBudget(
        budget,
        spentCents: summarizeMonth(oct, ledger([e])).spentIn('compras'),
        monthIncomeCents: 0,
      );

      expect(evaluate(cheio).band, BudgetBand.exceeded);
      expect(
        evaluate(entry('d', day(5), -10000, [ana(-8000)])).band,
        BudgetBand.within,
      );
    });

    test('R19.2 o ritmo e a projeção contam só a dona', () {
      final today = day(10);
      final entries = ledger([
        entry('e', day(2), -10000, [ana(-4000)]),
        entry('f', day(4), -3000, [bia(-3000)]),
      ]);

      final curve = dailyCumulativeSpend(oct, entries, today: today);

      expect(curve[1], 6000);
      expect(curve.last, 6000);
      expect(projectMonthEnd(oct, entries, today: today), 18600);
    });

    test('R19.2 estorno com parte de outros abate só a parte da dona', () {
      final purchase = entry('g', day(3), -10000, [ana(-4000)]);
      final refund = entry('h', day(8), 5000, [
        ana(2000),
      ], type: TransactionType.refund);

      final s = summarizeMonth(oct, ledger([purchase, refund]));

      expect(s.spentCents, 6000 - 3000);
      expect(s.othersSpentCents, 4000 - 2000);
    });
  });

  group('R19.3 e R19.4 a receber e pagamento', () {
    test('R19.3 a parte dos outros vira a receber e fica fora de Entradas', () {
      final purchase = entry('a', day(5), -9000, [ana(-3000)]);

      final s = summarizeMonth(oct, ledger([purchase]));

      expect(s.incomeCents, 0);
      expect(s.incomeByCategory, isEmpty);
      expect(owed([purchase]), {'ana': 3000});
    });

    test(
      'R19.4 Pix ligado inteiro à pessoa não é entrada nem base do teto',
      () {
        final salary = entry(
          's',
          day(1),
          100000,
          const [],
          type: TransactionType.income,
          categoryId: 'salario',
        );
        final pix = entry(
          'p',
          day(9),
          5000,
          [ana(5000)],
          type: TransactionType.transferIn,
          categoryId: 'pix',
        );
        final budget = Budget(
          id: 'b1',
          categoryId: 'compras',
          kind: BudgetKind.percentOfIncome,
          basisPoints: 1000,
          validFrom: oct,
        );

        final s = summarizeMonth(oct, ledger([salary, pix]));
        final evaluation = evaluateBudget(
          budget,
          spentCents: 0,
          monthIncomeCents: s.incomeCents,
        );

        expect(s.incomeCents, 100000);
        expect(s.incomeByCategory.containsKey('pix'), isFalse);
        expect(evaluation.limitCents, 10000);
      },
    );

    test(
      'R19.4 só Pix ligado e sem renda de referência: aguardando entradas',
      () {
        final pix = entry('p', day(9), 5000, [
          ana(5000),
        ], type: TransactionType.transferIn);
        final budget = Budget(
          id: 'b1',
          categoryId: 'compras',
          kind: BudgetKind.percentOfIncome,
          basisPoints: 1000,
          validFrom: oct,
        );

        final s = summarizeMonth(oct, ledger([pix]));

        expect(s.incomeCents, 0);
        expect(
          evaluateBudget(
            budget,
            spentCents: 0,
            monthIncomeCents: s.incomeCents,
          ).band,
          BudgetBand.awaitingBase,
        );
      },
    );

    test('R19.4 pagamento parcial deixa saldo', () {
      final purchase = entry('a', day(5), -9000, [ana(-3000)]);
      final pix = entry('p', day(9), 1000, [
        ana(1000),
      ], type: TransactionType.transferIn);

      expect(owed([purchase, pix]), {'ana': 2000});
    });

    test('R19.4 pagamento a mais vira crédito da pessoa', () {
      final purchase = entry('a', day(5), -9000, [ana(-3000)]);
      final pix = entry('p', day(9), 4000, [
        ana(4000),
      ], type: TransactionType.transferIn);

      expect(owed([purchase, pix]), {'ana': -1000});
    });

    test('R19.3 cada pessoa tem o seu saldo', () {
      final purchase = entry('a', day(5), -9000, [ana(-3000), bia(-1500)]);

      expect(owed([purchase]), {'ana': 3000, 'bia': 1500});
    });

    test(
      'R19.3 staging, conciliado, transferência própria e fatura ficam fora da dívida',
      () {
        final counted = entry('a', day(5), -9000, [ana(-3000)]);
        final staging = entry('b', day(6), -9000, [
          ana(-3000),
        ], record: RecordStatus.staging);
        final reconciled = entry('c', day(7), -9000, [
          ana(-3000),
        ], reconciliation: ReconciliationStatus.reconciled);
        final own = entry(
          'd',
          day(8),
          -9000,
          [ana(-3000)],
          type: TransactionType.transferOut,
          ownTransfer: true,
        );
        final bill = entry('e', day(9), -9000, [
          ana(-3000),
        ], type: TransactionType.billPayment);

        expect(owed([counted, staging, reconciled, own, bill]), {'ana': 3000});
      },
    );
  });

  group('R19.6 e R19.7 partes refeitas', () {
    test('R19.6 mesma proporção, arredondando para baixo e sobra na dona', () {
      final shares = [ana(-3000), bia(-2000)];

      expect(rescaleShares(shares, fromCents: -10000, toCents: -12000), [
        ana(-3600),
        bia(-2400),
      ]);
      expect(rescaleShares(shares, fromCents: -10000, toCents: -10001), [
        ana(-3000),
        bia(-2000),
      ]);
    });

    test('R19.6 compra inteira de terceiros continua inteira e soma exato', () {
      final shares = [ana(-3333), bia(-3333), cai(-3334)];

      final scaled = rescaleShares(shares, fromCents: -10000, toCents: -10001);

      expect(scaled.fold<int>(0, (t, s) => t + s.amountCents), -10001);
      expect(scaled, [ana(-3333), bia(-3333), cai(-3335)]);
    });

    test(
      'R19.6 valor menor também soma exato quando era inteira de terceiros',
      () {
        final shares = [ana(-6000), bia(-4000)];

        final scaled = rescaleShares(shares, fromCents: -10000, toCents: -3333);

        expect(scaled.fold<int>(0, (t, s) => t + s.amountCents), -3333);
      },
    );

    test('R19.6 parte que vira zero sai', () {
      expect(
        rescaleShares([ana(-1)], fromCents: -10000, toCents: -5000),
        isEmpty,
      );
    });

    test('R19.6 refeita nunca passa do valor novo', () {
      final shares = [ana(-3333), bia(-3333)];

      final scaled = rescaleShares(shares, fromCents: -10000, toCents: -7777);

      expect(isValidSplit(-7777, scaled), isTrue);
    });

    test('R19.7 estorno total propõe as mesmas partes com sinal contrário', () {
      final shares = [ana(-3000), bia(-2000)];

      expect(rescaleShares(shares, fromCents: -10000, toCents: 10000), [
        ana(3000),
        bia(2000),
      ]);
    });

    test('R19.7 estorno parcial abate cada parte na mesma proporção', () {
      final shares = [ana(-3000), bia(-2000)];

      expect(rescaleShares(shares, fromCents: -10000, toCents: 5000), [
        ana(1500),
        bia(1000),
      ]);
    });

    test('R19.7 estorno que abate a dívida deixa o saldo certo', () {
      final purchase = entry('a', day(3), -10000, [ana(-3000), bia(-2000)]);
      final refund = entry(
        'r',
        day(8),
        5000,
        rescaleShares(purchase.shares, fromCents: -10000, toCents: 5000),
        type: TransactionType.refund,
      );

      expect(owed([purchase, refund]), {'ana': 1500, 'bia': 1000});
    });

    test('R19.7 estorno maior que a dívida vira crédito', () {
      final purchase = entry('a', day(3), -9000, [ana(-3000)]);
      final refund = entry('r', day(8), 9000, [
        ana(5000),
      ], type: TransactionType.refund);

      expect(owed([purchase, refund]), {'ana': -2000});
    });

    test('R19.6 parcelas absorvidas somam por pessoa', () {
      final merged = mergeShares([
        [ana(-1000), bia(-500)],
        [ana(-1000)],
        [bia(-500), cai(-200)],
      ]);

      expect(merged, [ana(-2000), bia(-1000), cai(-200)]);
    });
  });

  group('R19.8 Não vou receber', () {
    test('R19.8 depois de pagamento parcial, tira das compras mais novas', () {
      final older = entry('a', day(2, sep), -3000, [ana(-3000)]);
      final newer = entry('b', day(10), -2000, [ana(-2000)]);
      final pix = entry('p', day(12), 1000, [
        ana(1000),
      ], type: TransactionType.transferIn);
      final entries = [older, newer, pix];

      final waived = waiveBalance('ana', entries);

      expect(waived, {'b': 0, 'a': -1000});
      expect(owed(afterWaive('ana', entries, waived)), {'ana': 0});
    });

    test('R19.8 o gasto volta à dona no mês da compra', () {
      final older = entry('a', day(2, sep), -3000, [ana(-3000)]);
      final newer = entry('b', day(10), -2000, [ana(-2000)]);
      final entries = [older, newer];
      expect(summarizeMonth(sep, ledger(entries)).spentCents, 0);

      final after = afterWaive('ana', entries, waiveBalance('ana', entries));

      expect(summarizeMonth(sep, ledger(after)).spentCents, 3000);
      expect(summarizeMonth(oct, ledger(after)).spentCents, 2000);
      expect(owed(after), isEmpty);
    });

    test('R19.8 com saldo zero ou crédito não faz nada', () {
      final purchase = entry('a', day(5), -3000, [ana(-3000)]);
      final exact = entry('p', day(9), 3000, [
        ana(3000),
      ], type: TransactionType.transferIn);
      final more = entry('q', day(10), 500, [
        ana(500),
      ], type: TransactionType.transferIn);

      expect(waiveBalance('ana', [purchase, exact]), isEmpty);
      expect(waiveBalance('ana', [purchase, exact, more]), isEmpty);
      expect(waiveBalance('ana', const []), isEmpty);
      expect(waiveBalance('bia', [purchase]), isEmpty);
    });

    test('R19.8 em compra parcelada tira das parcelas mais novas', () {
      final bought = day(5);
      final entries = [
        entry('z', bought, -1000, [ana(-1000)]),
        entry('a', bought, -1000, [ana(-1000)], competence: oct.next),
        entry('b', bought, -1000, [ana(-1000)], competence: oct.next.next),
        entry('p', day(12), 1000, [
          ana(1000),
        ], type: TransactionType.transferIn),
      ];

      expect(waiveBalance('ana', entries), {'b': 0, 'a': 0});
    });

    test('R19.7 R19.8 compra já estornada não volta ao gasto da dona', () {
      final entries = [
        entry('a', day(2, sep), -3000, [ana(-3000)]),
        entry('b', day(10), -2000, [ana(-2000)], merchant: 'Tênis'),
        entry(
          'r',
          day(15),
          2000,
          [ana(2000)],
          type: TransactionType.refund,
          merchant: 'Tênis',
        ),
      ];

      expect(waiveBalance('ana', entries), {'a': 0});
    });

    test('R19.7 R19.8 estorno parcial deixa voltar só o resto da compra', () {
      final entries = [
        entry('b', day(10), -2000, [ana(-2000)], merchant: 'Tênis'),
        entry(
          'r',
          day(15),
          500,
          [ana(500)],
          type: TransactionType.refund,
          merchant: 'Tênis',
        ),
      ];

      expect(waiveBalance('ana', entries), {'b': -500});
    });

    test('R19.8 só mexe na pessoa escolhida', () {
      final purchase = entry('a', day(5), -9000, [ana(-3000), bia(-2000)]);

      final waived = waiveBalance('ana', [purchase]);
      final after = afterWaive('ana', [purchase], waived);

      expect(waived, {'a': 0});
      expect(owed(after), {'bia': 2000});
    });

    test('R19.8 empate de data se desfaz pelo id, o maior primeiro', () {
      final first = entry('a1', day(5), -3000, [ana(-3000)]);
      final second = entry('a2', day(5), -3000, [ana(-3000)]);
      final pix = entry('p', day(9), 3000, [
        ana(3000),
      ], type: TransactionType.transferIn);

      final waived = waiveBalance('ana', [first, pix, second]);

      expect(waived, {'a2': 0});
    });

    test('R19.8 staging e conciliado não entram nem são alterados', () {
      final counted = entry('a', day(5), -3000, [ana(-3000)]);
      final staging = entry('b', day(6), -3000, [
        ana(-3000),
      ], record: RecordStatus.staging);
      final reconciled = entry('c', day(7), -3000, [
        ana(-3000),
      ], reconciliation: ReconciliationStatus.reconciled);

      final waived = waiveBalance('ana', [counted, staging, reconciled]);

      expect(waived, {'a': 0});
    });
  });

  group('R19.1 e R9.7 partes de uma compra parcelada', () {
    int total(Iterable<List<PersonShare>> parts, String personId) => parts
        .expand((p) => p)
        .where((s) => s.personId == personId)
        .fold(0, (t, s) => t + s.amountCents);

    test('R19.1 R9.7 a soma das parcelas é a parte da pessoa no total', () {
      final parts = splitSharesAcross([ana(-3333)], List.filled(10, -1000));

      expect(parts, hasLength(10));
      expect(total(parts, 'ana'), -3333);
    });

    test(
      'R19.1 R9.7 dividida ao meio entre duas pessoas, cada parcela é delas',
      () {
        final cents = [-3334, -3333, -3333];

        final parts = splitSharesAcross([ana(-5000), bia(-5000)], cents);

        expect(total(parts, 'ana'), -5000);
        expect(total(parts, 'bia'), -5000);
        for (var i = 0; i < cents.length; i++) {
          expect(parts[i].fold<int>(0, (t, s) => t + s.amountCents), cents[i]);
        }
      },
    );

    test('R19.1 R9.7 valores minúsculos continuam válidos', () {
      final cents = [-1, -1, -1];

      final parts = splitSharesAcross([ana(-1)], cents);

      expect(total(parts, 'ana'), -1);
      for (var i = 0; i < cents.length; i++) {
        expect(isValidSplit(cents[i], parts[i]), isTrue);
      }
    });

    test('R19.1 R9.7 nenhuma parcela passa do valor dela', () {
      final cents = [-3334, -3333, -3333];

      final parts = splitSharesAcross([
        ana(-3333),
        bia(-3333),
        cai(-3334),
      ], cents);

      for (var i = 0; i < cents.length; i++) {
        expect(isValidSplit(cents[i], parts[i]), isTrue);
      }
      expect(total(parts, 'cai'), -3334);
    });

    test('R19.1 R9.7 parcela de entrada mantém o sinal', () {
      final parts = splitSharesAcross([ana(500)], [500, 500]);

      expect(total(parts, 'ana'), 500);
      expect(parts.expand((p) => p).every((s) => s.amountCents > 0), isTrue);
    });

    test('R19.1 R9.7 divisão inválida não gera partes', () {
      final parts = splitSharesAcross([ana(-9000)], [-1000, -1000]);

      expect(parts, [isEmpty, isEmpty]);
    });
  });

  group('R19.5 parte da parcela seguinte', () {
    test('R19.5 mesmo valor repete as partes', () {
      final shares = [ana(-3000)];

      expect(shareForAmount(shares, fromCents: -9000, toCents: -9000), shares);
    });

    test('R19.5 valor diferente refaz na mesma proporção', () {
      expect(shareForAmount([ana(-3000)], fromCents: -9000, toCents: -6000), [
        ana(-2000),
      ]);
    });
  });

  group('R19.8 partes iguais', () {
    test(
      'R19.8 mesmas pessoas e valores contam como iguais, em qualquer ordem',
      () {
        expect(
          sameShares([ana(-1000), bia(-500)], [bia(-500), ana(-1000)]),
          isTrue,
        );
        expect(sameShares(const [], const []), isTrue);
      },
    );

    test('R19.8 valor, pessoa ou quantidade diferente não é igual', () {
      expect(sameShares([ana(-1000)], [ana(-900)]), isFalse);
      expect(sameShares([ana(-1000)], [bia(-1000)]), isFalse);
      expect(sameShares([ana(-1000)], [ana(-1000), bia(-100)]), isFalse);
    });
  });
}
