import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';
import 'package:vilanance/transactions/application/transaction_filter.dart';

final oct = YearMonth(2026, 10);

TransactionRow row(
  String id,
  int cents, {
  int day = 10,
  TransactionOrigin origin = TransactionOrigin.manual,
  ReconciliationStatus? status = ReconciliationStatus.awaiting,
  String description = 'Cinema',
  String? original,
  String account = 'cartao',
  String? category = 'lazer',
  TransactionType? type,
  bool ownTransfer = false,
}) => TransactionRow(
  id: id,
  accountId: account,
  origin: origin,
  purchaseDate: DateTime.utc(2026, 10, day),
  competence: oct,
  originalDescription: original,
  cleanDescription: description,
  amountCents: cents,
  type: type ?? (cents > 0 ? TransactionType.income : TransactionType.purchase),
  categoryId: category,
  ownTransfer: ownTransfer,
  recordStatus: RecordStatus.confirmed,
  includedInBatch: true,
  duplicateFlag: DedupFlag.none,
  pairDeclined: false,
  othersCents: 0,
  sharesOneOff: false,
  reconciliationStatus: origin == TransactionOrigin.manual ? status : null,
  createdAt: DateTime.utc(2026, 10, day),
);

List<String> ids(List<DayGroup> groups) => [
  for (final g in groups)
    for (final r in g.items) r.id,
];

TransactionList list(
  List<TransactionRow> rows,
  TransactionFilter filter, {
  Set<String> paired = const {},
}) => listTransactions(
  oct,
  rows,
  filter,
  pairedImportedIds: paired,
  trackedIds: const {'lazer'},
);

void main() {
  final all = TransactionFilter();

  test('agrupa por dia com o total que conta', () {
    final groups = filterAndGroup(
      [
        row('a', -3000, day: 12),
        row('b', 50000, day: 12, category: 'salario'),
        row('c', -1000, day: 12, ownTransfer: true),
        row('d', -2000, day: 10),
      ],
      all,
      pairedImportedIds: const {},
      trackedIds: const {},
    );
    expect(groups.map((g) => g.day.day), [12, 10]);
    expect(groups.first.totalCents, 47000, reason: 'transferência não soma');
    expect(groups.last.totalCents, -2000);
  });

  test('R15.2 investimento só aparece em "Tudo" e não soma no dia', () {
    final rows = [
      row(
        'aporte',
        -50000,
        origin: TransactionOrigin.imported,
        category: investmentCategoryId,
      ),
      row(
        'resgate',
        20000,
        origin: TransactionOrigin.imported,
        category: investmentWithdrawalCategoryId,
      ),
      row('gasto', -3000, origin: TransactionOrigin.imported),
    ];
    final everything = list(rows, all);
    expect(ids(everything.groups), ['aporte', 'resgate', 'gasto']);
    expect(everything.groups.single.totalCents, -3000);
    expect(everything.spentCents, 3000);
    expect(everything.incomeCents, 0);
    expect(ids(list(rows, all.copyWith(segment: KindSegment.expense)).groups), [
      'gasto',
    ]);
    expect(
      ids(list(rows, all.copyWith(segment: KindSegment.income)).groups),
      isEmpty,
    );
  });

  test('R11.6 manual conciliado só aparece com o filtro "Conciliado"', () {
    final rows = [
      row('m', -8000, status: ReconciliationStatus.reconciled),
      row('i', -8000, origin: TransactionOrigin.imported),
      row('x', -500, origin: TransactionOrigin.imported),
    ];
    List<String> by(TransactionFilter f) => ids(
      filterAndGroup(rows, f, pairedImportedIds: {'i'}, trackedIds: {'lazer'}),
    );
    expect(by(all), ['i', 'x']);
    final reconciled = all.copyWith(
      reconciliation: () => ReconciliationFilter.reconciled,
    );
    expect(by(reconciled), ['m', 'i']);
    final notLaunched = all.copyWith(
      reconciliation: () => ReconciliationFilter.notLaunched,
    );
    expect(by(notLaunched), ['x']);
  });

  test('busca na descrição limpa e na original, sem acento nem caixa', () {
    final rows = [
      row('a', -100, description: 'Padaria São João'),
      row(
        'b',
        -100,
        description: 'Uber',
        original: 'UBER *TRIP HELP.UBER.COM',
        origin: TransactionOrigin.imported,
      ),
      row('c', -100, description: 'Mercado'),
    ];
    List<String> search(String q) =>
        ids(list(rows, all.copyWith(query: q)).groups);
    expect(search('sao joao'), ['a']);
    expect(search('trip'), ['b']);
    expect(search(''), hasLength(3));
  });

  test('T03 filtros de conta, categoria, tipo, origem e estado', () {
    final rows = [
      row('a', -100, account: 'bb', category: 'mercado'),
      row('b', 900, category: 'salario'),
      row('c', -100, status: ReconciliationStatus.notFound),
      row('d', -100, origin: TransactionOrigin.imported),
    ];
    List<String> by(TransactionFilter f) => ids(list(rows, f).groups);

    expect(by(all.copyWith(accountIds: {'bb'})), ['a']);
    expect(by(all.copyWith(categoryIds: {'salario'})), ['b']);
    expect(by(all.copyWith(segment: KindSegment.income)), ['b']);
    expect(by(all.copyWith(origin: () => TransactionOrigin.imported)), ['d']);
    expect(
      by(all.copyWith(reconciliation: () => ReconciliationFilter.notFound)),
      ['c'],
    );
    expect(
      by(all.copyWith(categoryIds: {'salario'}).copyWith(categoryIds: {})),
      hasLength(4),
      reason: 'limpar volta a todas',
    );
  });

  final mixed = [
    row('compra', -10000),
    row('pix', -2000, type: TransactionType.transferOut, category: null),
    row('estorno', 1500, type: TransactionType.refund),
    row('tarifa', -300, type: TransactionType.fee, category: 'tarifas'),
    row('salario', 500000, category: 'salario'),
    row(
      'recebido',
      7000,
      type: TransactionType.transferIn,
      category: null,
      account: 'bb',
    ),
    row(
      'fatura',
      -90000,
      type: TransactionType.billPayment,
      category: null,
      account: 'bb',
    ),
    row('propria', -4000, ownTransfer: true),
    row('absorvido', -800, status: ReconciliationStatus.reconciled),
    row('absorveu', -800, origin: TransactionOrigin.imported),
  ];

  group('§5.2 lados e totais', () {
    TransactionList shown(TransactionFilter f) =>
        list(mixed, f, paired: {'absorveu'});

    test('§5.2 Gastos leva Pix a terceiros e estorno, nunca pagamento de '
        'fatura nem transferência própria', () {
      final result = shown(all.copyWith(segment: KindSegment.expense));
      expect(ids(result.groups), [
        'compra',
        'pix',
        'estorno',
        'tarifa',
        'absorveu',
      ]);
      expect(result.count, 5);
      expect(result.spentCents, 10000 + 2000 - 1500 + 300 + 800);
      expect(result.incomeCents, 0);
    });

    test('§5.2 Entradas não leva estorno nem transferência própria', () {
      final result = shown(all.copyWith(segment: KindSegment.income));
      expect(ids(result.groups), ['salario', 'recebido']);
      expect(result.count, 2);
      expect(result.spentCents, 0);
      expect(result.incomeCents, 507000);
    });

    test('R2 os totais sem filtro e por lado são os do Início', () {
      final home = summarizeMonth(oct, mixed.map(toLedgerEntry));
      final everything = shown(all);
      expect(everything.spentCents, home.spentCents);
      expect(everything.incomeCents, home.incomeCents);
      expect(
        shown(all.copyWith(segment: KindSegment.expense)).spentCents,
        home.spentCents,
      );
      expect(
        shown(all.copyWith(segment: KindSegment.income)).incomeCents,
        home.incomeCents,
      );
      expect(everything.count, mixed.length - 1);
    });

    test('R11.6 o manual conciliado mostrado em "Conciliado" não soma', () {
      final result = shown(
        all.copyWith(reconciliation: () => ReconciliationFilter.reconciled),
      );
      expect(ids(result.groups), ['absorvido', 'absorveu']);
      expect(result.count, 2);
      expect(result.spentCents, 800);
    });

    test('T03 Transferências reúne enviadas, recebidas, entre contas e '
        'pagamento de fatura, e cruza com o lado', () {
      final transfers = all.copyWith(transfersOnly: true);
      expect(ids(shown(transfers).groups), [
        'pix',
        'recebido',
        'fatura',
        'propria',
      ]);
      expect(
        ids(shown(transfers.copyWith(segment: KindSegment.expense)).groups),
        ['pix'],
      );
    });
  });

  group('Conferir', () {
    final rows = [
      row('aguardando', -100),
      row('naoEncontrado', -200, status: ReconciliationStatus.notFound),
      row('naoLancado', -300, origin: TransactionOrigin.imported),
      row(
        'pixNaoLancado',
        -350,
        origin: TransactionOrigin.imported,
        type: TransactionType.transferOut,
      ),
      row(
        'uber',
        -400,
        origin: TransactionOrigin.imported,
        category: 'transporte',
      ),
      row(
        'salario',
        500000,
        origin: TransactionOrigin.imported,
        category: 'salario',
      ),
      row(
        'semCategoria',
        -500,
        origin: TransactionOrigin.imported,
        category: null,
      ),
      row(
        'propria',
        -600,
        origin: TransactionOrigin.imported,
        type: TransactionType.transferOut,
        ownTransfer: true,
      ),
      row('pareado', -700, origin: TransactionOrigin.imported),
      row('absorvido', -700, status: ReconciliationStatus.reconciled),
      row('carteira', -800, status: ReconciliationStatus.none),
    ];
    TransactionList shown(TransactionFilter f) =>
        list(rows, f, paired: {'pareado'});

    test('R11.8 Conferir traz só o não encontrado', () {
      final result = shown(all.copyWith(segment: KindSegment.review));
      expect(ids(result.groups), ['naoEncontrado']);
      expect(result.reviewCount, 1);
    });

    test('R11.9 aguardando e não lançado seguem nos filtros avançados', () {
      List<String> idsIn(ReconciliationFilter state) =>
          ids(shown(all.copyWith(reconciliation: () => state)).groups);
      expect(idsIn(ReconciliationFilter.awaiting), ['aguardando']);
      expect(idsIn(ReconciliationFilter.notLaunched), [
        'naoLancado',
        'pixNaoLancado',
      ]);
    });

    test('R11.8/R11.9 "Manter" e "Não lançado" não entram em Conferir', () {
      final result = list([
        row('mantido', -100),
        row('naoLancado', -300, origin: TransactionOrigin.imported),
      ], all.copyWith(segment: KindSegment.review));
      expect(result.reviewCount, 0);
      expect(ids(result.groups), isEmpty);
    });

    test('R11.9 importado sem par fora das acompanhadas não tem situação', () {
      final result = shown(all);
      ReconciliationFilter? stateOf(String id) =>
          result.stateOf(rows.singleWhere((r) => r.id == id));
      expect(stateOf('naoLancado'), ReconciliationFilter.notLaunched);
      expect(stateOf('pareado'), ReconciliationFilter.reconciled);
      expect(stateOf('uber'), isNull);
      expect(stateOf('salario'), isNull);
      expect(stateOf('semCategoria'), isNull);
      expect(stateOf('propria'), isNull);
    });

    test('T03 o contador de Conferir é do mês, com qualquer filtro', () {
      final filtered = all.copyWith(
        query: 'nada casa',
        accountIds: {'outra'},
        categoryIds: {'x'},
        segment: KindSegment.income,
        transfersOnly: true,
      );
      expect(shown(filtered).count, 0);
      expect(shown(filtered).reviewCount, 1);
    });
  });

  group('T03 conta e categoria', () {
    final rows = [
      row('a', -100, account: 'nu', category: 'lazer'),
      row('b', -100, account: 'bb', category: 'mercado'),
      row('c', -100, account: 'nu', category: null),
      row('d', -100, account: 'carteira', category: 'lazer'),
      row('e', -100, account: 'bb', category: 'saude'),
    ];
    List<String> by(TransactionFilter f) => ids(list(rows, f).groups);

    test('T03 somam na mesma fileira e cruzam entre fileiras', () {
      final two = all.copyWith(categoryIds: {'lazer', 'mercado'});
      expect(by(two), ['a', 'b', 'd']);
      expect(by(all.copyWith(accountIds: {'nu', 'bb'})), ['a', 'b', 'c', 'e']);
      expect(by(two.copyWith(accountIds: {'nu', 'bb'})), ['a', 'b']);
    });

    test('T13 "Sem categoria" filtra sozinha e junto das outras', () {
      expect(by(all.copyWith(categoryIds: {null})), ['c']);
      expect(by(all.copyWith(categoryIds: {null, 'saude'})), ['c', 'e']);
      expect(by(all.copyWith(categoryIds: {})), hasLength(5));
    });
  });

  group('T03 busca por valor', () {
    final rows = [
      row('a', -4290, description: 'Padaria'),
      row('b', -123456, description: 'Notebook'),
      row('c', 42000, description: 'Freela'),
      row('d', -900, description: 'Linha 42'),
      row('e', -1420, description: 'Café'),
      row('f', -14200, description: 'Tênis'),
    ];
    List<String> search(String q) =>
        ids(list(rows, all.copyWith(query: q)).groups);

    for (final query in ['42,90', '42.90', r'R$ 42,90', r'-R$42,90', '42,9']) {
      test('T03 "$query" acha o valor, sem olhar o sinal', () {
        expect(search(query), ['a']);
      });
    }

    for (final query in ['1.234,56', '1234,56', '1.234']) {
      test('T03 "$query" acha o valor com milhar', () {
        expect(search(query), ['b']);
      });
    }

    test('T03 "42" acha a descrição com 42 e os reais que começam por 42', () {
      expect(search('42'), ['a', 'c', 'd']);
    });

    test('T03 digitar o milhar não perde o valor no meio do caminho', () {
      for (final query in ['1', '1.', '1.2', '1.23', '1.234', '1.234,']) {
        expect(search(query), contains('b'), reason: query);
      }
      expect(search('1.2'), ['b']);
      expect(search('1.4'), isEmpty);
    });

    test('T03 zero, vírgula e "R\$" sozinhos não quebram a busca', () {
      for (final query in ['0', ',', r'R$', '.']) {
        expect(search(query), isEmpty, reason: query);
      }
    });

    test('T03 busca vazia não filtra', () {
      expect(search('  '), hasLength(6));
    });
  });

  test('T03 filtros iguais são iguais e os conjuntos não mudam', () {
    final a = all.copyWith(categoryIds: {'x', null}, accountIds: {'nu', 'bb'});
    final b = all.copyWith(categoryIds: {null, 'x'}, accountIds: {'bb', 'nu'});
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(a.copyWith(transfersOnly: true)));
    expect(() => a.categoryIds.add('y'), throwsUnsupportedError);
    expect(() => a.accountIds.add('y'), throwsUnsupportedError);

    final source = {'x'};
    final copy = TransactionFilter(categoryIds: source);
    source.add('y');
    expect(copy.categoryIds, {'x'});
  });
}
