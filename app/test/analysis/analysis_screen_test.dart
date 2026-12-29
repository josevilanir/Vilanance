import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/analysis/presentation/category_bars.dart';
import 'package:vilanance/analysis/presentation/category_donut.dart';
import 'package:vilanance/analysis/presentation/category_line.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/home/application/home_providers.dart';
import 'package:vilanance/home/presentation/home_screen.dart';
import 'package:vilanance/home/presentation/tracked_row.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/theme/tokens.dart';
import 'package:vilanance/transactions/application/transactions_list_providers.dart';
import 'package:vilanance/transactions/presentation/list/transactions_screen.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String card;
  late String checking;
  late Map<SystemCategory, String> cat;

  Future<void> insert(
    String description,
    int cents, {
    SystemCategory? category,
    int day = 12,
    int month = 10,
    TransactionType type = TransactionType.purchase,
    TransactionOrigin origin = TransactionOrigin.imported,
    ReconciliationStatus? status,
    String? reconciledWith,
    RecordStatus record = RecordStatus.confirmed,
    bool ownTransfer = false,
    String? account,
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: description,
          accountId: account ?? card,
          origin: origin,
          purchaseDate: DateTime.utc(2026, month, day),
          competence: YearMonth(2026, month),
          cleanDescription: description,
          amountCents: cents,
          type: type,
          categoryId: Value(cat[category]),
          recordStatus: record,
          reconciliationStatus: Value(status),
          reconciledWithId: Value(reconciledWith),
          ownTransfer: Value(ownTransfer),
          createdAt: testToday,
        ),
      );

  Future<void> seedMass() async {
    await insert(
      'Cinema à mão',
      -8000,
      category: SystemCategory.leisure,
      origin: TransactionOrigin.manual,
      status: ReconciliationStatus.reconciled,
      reconciledWith: 'Cinemark',
    );
    await insert('Cinemark', -8000, category: SystemCategory.leisure);
    await insert(
      'Ingresso estornado',
      1000,
      category: SystemCategory.leisure,
      type: TransactionType.refund,
      day: 13,
    );
    await insert('Pizza', -6500, category: SystemCategory.restaurants);
    await insert('Sem nome', -6200);
    await insert('Loja', -6000, category: SystemCategory.shopping);
    await insert('Feira', -5000, category: SystemCategory.groceries);
    await insert('Ônibus', -4000, category: SystemCategory.transport);
    await insert(
      'Pix ao João',
      -3000,
      category: SystemCategory.transfers,
      type: TransactionType.transferOut,
      account: checking,
    );
    await insert('Farmácia', -2000, category: SystemCategory.health);
    await insert('Música', -1500, category: SystemCategory.subscriptions);
    await insert(
      'Pagamento da fatura',
      -50000,
      type: TransactionType.billPayment,
      account: checking,
    );
    await insert(
      'Para a poupança',
      -20000,
      type: TransactionType.transferOut,
      ownTransfer: true,
      account: checking,
    );
    await insert(
      'Da poupança',
      20000,
      type: TransactionType.transferIn,
      ownTransfer: true,
      account: checking,
    );
    await insert(
      'Em revisão',
      -9999,
      category: SystemCategory.leisure,
      record: RecordStatus.staging,
    );
    await insert(
      'Salário do mês',
      500000,
      category: SystemCategory.salary,
      type: TransactionType.income,
      account: checking,
    );
    await insert(
      'Pix recebido',
      4000,
      type: TransactionType.transferIn,
      account: checking,
    );
    await insert(
      'Show de setembro',
      -12345,
      category: SystemCategory.leisure,
      month: 9,
    );
  }

  Future<void> percentBudget(SystemCategory category) =>
      BudgetsRepository(db).insert(
        Budget(
          id: 'teto-${category.name}',
          categoryId: cat[category]!,
          kind: BudgetKind.percentOfIncome,
          basisPoints: 1000,
          validFrom: YearMonth(2026, 1),
        ),
      );

  Future<void> budget(SystemCategory category, int cents) =>
      BudgetsRepository(db).insert(
        Budget(
          id: 'teto-${category.name}',
          categoryId: cat[category]!,
          kind: BudgetKind.fixedAmount,
          amountCents: cents,
          validFrom: YearMonth(2026, 1),
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    Future<String> account(String name, AccountKind kind) =>
        AccountsRepository(db).create(
          name: name,
          institution: Institution.nubank,
          kind: kind,
          now: DateTime.utc(2026),
        );
    card = await account('Nubank Cartão', AccountKind.creditCard);
    checking = await account('Nubank Conta', AccountKind.checking);
    cat = await CategoriesRepository(db).systemIds();
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> open(
    WidgetTester tester, {
    double width = 412,
    double height = 2400,
    double scale = 1,
    List<Override> overrides = const [],
  }) async {
    await pumpApp(tester, db, overrides: overrides);
    tester.view.physicalSize = Size(width * 3, height * 3);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
  }

  final donut = find.byType(CategoryDonut);
  final bars = find.byType(CategoryBars);
  final panel = find.byKey(const Key('category-entries'));

  Finder inside(Finder of, String text) =>
      find.descendant(of: of, matching: find.text(text));

  Finder homeRow(String name) => find.descendant(
    of: find.byKey(const Key('category-breakdown')),
    matching: find.text(name),
  );

  Future<void> openFromHome(WidgetTester tester, String name) =>
      tap(tester, homeRow(name));

  Future<void> closeEntries(WidgetTester tester) async {
    expect(panel, findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await settle(tester);
    expect(panel, findsNothing);
  }

  Future<void> openAnalysis(WidgetTester tester, String name) async {
    await openFromHome(tester, name);
    await closeEntries(tester);
  }

  String textOf(WidgetTester tester, Key key) =>
      tester.widget<Text>(find.byKey(key)).data!;

  int centsOf(String text) {
    final digits = int.parse(text.replaceAll(RegExp(r'\D'), ''));
    return text.startsWith('-') ? -digits : digits;
  }

  int listedCents(WidgetTester tester) {
    final money = find.descendant(
      of: panel,
      matching: find.textContaining(RegExp(r'^[+-]R\$')),
    );
    return tester
        .widgetList<Text>(money)
        .fold(0, (sum, t) => sum + centsOf(t.data!));
  }

  void expectListed(List<String> shown) {
    for (final description in [
      'Cinema à mão',
      'Cinemark',
      'Ingresso estornado',
      'Pizza',
      'Sem nome',
      'Loja',
      'Feira',
      'Ônibus',
      'Pix ao João',
      'Farmácia',
      'Música',
      'Pagamento da fatura',
      'Para a poupança',
      'Da poupança',
      'Em revisão',
      'Salário do mês',
      'Pix recebido',
      'Show de setembro',
    ]) {
      expect(
        inside(panel, description),
        shown.contains(description) ? findsOneWidget : findsNothing,
        reason: description,
      );
    }
  }

  testWidgets('T02 Por categoria abre o T13 no mesmo mês, com ela escolhida', (
    tester,
  ) async {
    await seedMass();
    await open(tester);
    await tap(tester, find.byTooltip('Mês anterior'));

    await openFromHome(tester, 'Lazer');

    expect(find.text('Análise'), findsNothing);
    expect(donut, findsOneWidget);
    expect(find.text('Setembro'), findsOneWidget);
    expect(textOf(tester, const Key('category-total')), r'R$ 123,45');
    expectListed(['Show de setembro']);
    await unmountApp(tester);
  });

  testWidgets('T02 Por categoria: percentual sobre as categorias positivas', (
    tester,
  ) async {
    await insert('Feira', -5000, category: SystemCategory.groceries);
    await insert(
      'Devolução',
      3000,
      category: SystemCategory.shopping,
      type: TransactionType.refund,
    );
    await open(tester);

    expect(homeRow('100%'), findsOneWidget);
    await openFromHome(tester, 'Mercado');
    expect(inside(donut, '100%'), findsOneWidget);
    expect(inside(donut, r'R$ 20,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T13 Gastos e Entradas, Rosca e Barras: os totais do Início', (
    tester,
  ) async {
    await seedMass();
    await open(tester);
    expect(inside(find.byType(HomeScreen), r'R$ 412,00'), findsOneWidget);
    await openAnalysis(tester, 'Lazer');

    expect(inside(donut, r'R$ 412,00'), findsOneWidget);
    expect(inside(donut, 'Demais'), findsOneWidget);
    expect(inside(donut, r'R$ 70,00'), findsOneWidget);

    await tap(tester, find.text('Barras'));
    expect(donut, findsNothing);
    expect(textOf(tester, const Key('analysis-total')), r'R$ 412,00');
    expect(inside(bars, r'R$ 70,00'), findsOneWidget);
    expect(inside(bars, 'Saúde'), findsOneWidget);

    await tap(tester, find.text('Entradas'));
    expect(textOf(tester, const Key('analysis-total')), r'R$ 5.040,00');
    expect(inside(bars, r'R$ 5.000,00'), findsOneWidget);
    expect(inside(bars, r'R$ 40,00'), findsOneWidget);

    await tap(tester, find.text('Rosca'));
    expect(inside(donut, r'R$ 5.040,00'), findsOneWidget);
    expect(inside(donut, 'Sem categoria'), findsOneWidget);
    await unmountApp(tester);
  });

  for (final (name, total, count, shown) in [
    ('Lazer', 7000, 2, ['Cinemark', 'Ingresso estornado']),
    ('Sem categoria', 6200, 1, ['Sem nome']),
    ('Demais', 6500, 3, ['Pix ao João', 'Farmácia', 'Música']),
  ]) {
    testWidgets('R11.6 T13 $name: a lista soma a fatia e o Extrato confere', (
      tester,
    ) async {
      await seedMass();
      await open(tester);
      await openAnalysis(tester, 'Mercado');

      await tap(tester, inside(donut, name));

      final shownTotal = textOf(tester, const Key('category-total'));
      expect(centsOf(shownTotal), total);
      expect(
        find.descendant(
          of: find.ancestor(
            of: inside(donut, name),
            matching: find.byType(CategoryLine),
          ),
          matching: find.text(shownTotal),
        ),
        findsOneWidget,
      );
      expect(-listedCents(tester), total);
      expectListed(shown);

      await tap(tester, find.text('Ver no Extrato'));

      expect(donut, findsNothing);
      expect(
        find.text(
          '$count lançamento${count > 1 ? 's' : ''} · gastos $shownTotal',
        ),
        findsOneWidget,
      );
      await unmountApp(tester);
    });
  }

  testWidgets('T13 "Sem categoria" no Início abre o T13 nela', (tester) async {
    await seedMass();
    await open(tester);

    await openFromHome(tester, 'Sem categoria');

    expect(textOf(tester, const Key('category-total')), r'R$ 62,00');
    expectListed(['Sem nome']);
    await unmountApp(tester);
  });

  testWidgets('R2.4 T13 Entradas: lista, total e "Ver no Extrato" conferem', (
    tester,
  ) async {
    await seedMass();
    await open(tester);

    await tap(tester, find.byKey(const Key('home-income')));
    expect(inside(donut, r'R$ 5.040,00'), findsOneWidget);
    expect(panel, findsNothing);

    await tap(tester, inside(donut, 'Sem categoria'));
    expect(textOf(tester, const Key('category-total')), r'R$ 40,00');
    expect(listedCents(tester), 4000);
    expectListed(['Pix recebido']);

    await tap(tester, find.text('Ver no Extrato'));
    expect(find.text(r'1 lançamento · entradas R$ 40,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 mês só com entradas: tocar em Entradas abre o T13 nelas', (
    tester,
  ) async {
    await insert(
      'Salário do mês',
      500000,
      category: SystemCategory.salary,
      type: TransactionType.income,
    );
    await open(tester);

    await tap(tester, find.byKey(const Key('home-income')));

    expect(inside(donut, r'R$ 5.000,00'), findsNWidgets(2));
    expect(inside(donut, 'Salário'), findsOneWidget);
    await tap(tester, find.text('Gastos'));
    expect(find.text('Nenhum gasto em outubro.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T13 mês vazio tem mensagem por lado', (tester) async {
    await insert('Feira', -5000, category: SystemCategory.groceries, month: 9);
    await open(tester);
    await tap(tester, find.byTooltip('Mês anterior'));
    await openAnalysis(tester, 'Mercado');
    await tap(tester, find.byTooltip('Próximo mês'));

    expect(find.text('Nenhum gasto em outubro.'), findsOneWidget);
    expect(donut, findsNothing);
    expect(panel, findsNothing);
    await tap(tester, find.text('Entradas'));
    expect(find.text('Nenhuma entrada em outubro.'), findsOneWidget);
    await tap(tester, find.text('Barras'));
    expect(find.text('Nenhuma entrada em outubro.'), findsOneWidget);
    expect(bars, findsNothing);
    await unmountApp(tester);
  });

  final refunds = find.byKey(const Key('refunds-line'));

  Future<void> openExpenses(WidgetTester tester) async {
    await tap(tester, find.byKey(const Key('home-income')));
    await tap(tester, find.text('Gastos'));
  }

  testWidgets('R2 estorno além do gasto aparece numa linha que fecha o total', (
    tester,
  ) async {
    await insert('Feira', -2000, category: SystemCategory.groceries);
    await insert('Loja', -1000, category: SystemCategory.shopping);
    await insert(
      'Devolução',
      9000,
      category: SystemCategory.shopping,
      type: TransactionType.refund,
    );
    await insert('Táxi', -500, category: SystemCategory.transport);
    await insert(
      'Táxi devolvido',
      500,
      category: SystemCategory.transport,
      type: TransactionType.refund,
    );
    await open(tester);
    await openAnalysis(tester, 'Mercado');

    expect(tester.takeException(), isNull);
    expect(inside(donut, r'-R$ 60,00'), findsOneWidget);
    expect(inside(donut, 'Compras'), findsNothing);
    expect(inside(donut, '100%'), findsOneWidget);
    expect(inside(refunds, 'Estornos além dos gastos'), findsOneWidget);
    expect(inside(refunds, r'-R$ 80,00'), findsOneWidget);

    await tap(tester, find.text('Barras'));
    expect(inside(bars, 'Compras'), findsNothing);
    expect(inside(refunds, r'-R$ 80,00'), findsOneWidget);
    expect(textOf(tester, const Key('analysis-total')), r'-R$ 60,00');

    await tap(tester, refunds);
    expect(textOf(tester, const Key('category-total')), r'-R$ 80,00');
    expect(inside(panel, 'Estornos além dos gastos'), findsOneWidget);
    for (final name in ['Loja', 'Devolução', 'Táxi', 'Táxi devolvido']) {
      expect(inside(panel, name), findsOneWidget, reason: name);
    }
    expect(inside(panel, 'Feira'), findsNothing);
    await closeEntries(tester);
    await tap(tester, find.text('Rosca'));
    await tap(tester, refunds);
    expect(textOf(tester, const Key('category-total')), r'-R$ 80,00');

    await tap(tester, find.text('Ver no Extrato'));
    expect(find.text(r'4 lançamentos · gastos -R$ 80,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T13 categoria só zerada não cria linha de estornos', (
    tester,
  ) async {
    await insert('Feira', -2000, category: SystemCategory.groceries);
    await insert('Táxi', -500, category: SystemCategory.transport);
    await insert(
      'Táxi devolvido',
      500,
      category: SystemCategory.transport,
      type: TransactionType.refund,
    );
    await open(tester);
    await openAnalysis(tester, 'Mercado');

    expect(refunds, findsNothing);
    await tap(tester, find.text('Entradas'));
    expect(refunds, findsNothing);
    await unmountApp(tester);
  });

  for (final (name, purchase) in [
    ('compra e estorno', 2000),
    ('só estorno', 0),
  ]) {
    testWidgets('R2 $name: Rosca e Barras mostram o líquido do Início', (
      tester,
    ) async {
      if (purchase > 0) {
        await insert('Feira', -purchase, category: SystemCategory.groceries);
      }
      await insert(
        'Devolução',
        5000,
        category: SystemCategory.groceries,
        type: TransactionType.refund,
      );
      final net = formatBrl(purchase - 5000);
      await open(tester);
      expect(inside(find.byType(HomeScreen), net), findsWidgets);
      await openExpenses(tester);

      expect(find.textContaining('Nenhum gasto'), findsNothing);
      expect(inside(donut, net), findsOneWidget);
      expect(inside(refunds, net), findsOneWidget);
      await tap(tester, find.text('Barras'));
      expect(find.textContaining('Nenhum gasto'), findsNothing);
      expect(textOf(tester, const Key('analysis-total')), net);
      expect(inside(refunds, net), findsOneWidget);
      await unmountApp(tester);
    });
  }

  testWidgets('R10.3 teto percentual sem base aparece aguardando entradas', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await percentBudget(SystemCategory.leisure);
    await percentBudget(SystemCategory.shopping);
    await insert('Cinema', -5000, category: SystemCategory.leisure);
    await open(tester);
    await openAnalysis(tester, 'Lazer');
    await tap(tester, find.text('Barras'));

    for (final name in ['Lazer', 'Compras']) {
      final line = find.ancestor(
        of: inside(bars, name),
        matching: find.byType(CategoryLine),
      );
      expect(inside(line, 'Aguardando entradas'), findsOneWidget, reason: name);
      expect(
        find.bySemanticsLabel(RegExp('$name, .*, Aguardando entradas')),
        findsOneWidget,
        reason: name,
      );
    }
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('T13 só com teto: nem Rosca nem Barras dizem que está vazio', (
    tester,
  ) async {
    await percentBudget(SystemCategory.shopping);
    await insert('Show', -5000, category: SystemCategory.leisure, month: 9);
    await open(tester);
    await tap(tester, find.byTooltip('Mês anterior'));
    await openAnalysis(tester, 'Lazer');
    await tap(tester, find.byTooltip('Próximo mês'));

    expect(find.textContaining('Nenhum gasto'), findsNothing);
    expect(inside(donut, r'R$ 0,00'), findsOneWidget);
    await tap(tester, find.text('Barras'));
    expect(find.textContaining('Nenhum gasto'), findsNothing);
    expect(inside(bars, 'Compras'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R3.4 arquivada não aparece em Barras como acompanhada', (
    tester,
  ) async {
    await budget(SystemCategory.shopping, 3000);
    await insert('Cinema', -5000, category: SystemCategory.leisure);
    await (db.update(db.categories)
          ..where((c) => c.id.equals(cat[SystemCategory.shopping]!)))
        .write(const CategoriesCompanion(archived: Value(true)));
    await open(tester);
    await openAnalysis(tester, 'Lazer');
    await tap(tester, find.text('Barras'));

    expect(inside(bars, 'Lazer'), findsOneWidget);
    expect(inside(bars, 'Compras'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T13 excluir o único lançamento da escolhida e voltar', (
    tester,
  ) async {
    await insert('Feira', -5000, category: SystemCategory.groceries);
    await insert('Loja', -3000, category: SystemCategory.shopping);
    await open(tester);
    await openFromHome(tester, 'Mercado');
    await tap(tester, inside(panel, 'Feira'));

    await tap(tester, find.byTooltip('Excluir'));

    expect(tester.takeException(), isNull);
    expect(panel, findsNothing);
    expect(inside(donut, r'R$ 30,00'), findsNWidgets(2));
    expect(inside(donut, 'Mercado'), findsNothing);
    await tap(tester, find.byTooltip('Voltar'));
    expect(tester.takeException(), isNull);
    expect(inside(find.byType(HomeScreen), r'R$ 30,00'), findsWidgets);
    expect(homeRow('Mercado'), findsNothing);
    await unmountApp(tester);
  });

  for (final door in ['T13', 'Acompanhados']) {
    testWidgets('T03 vir do Início por $door limpa busca e filtros', (
      tester,
    ) async {
      await seedMass();
      await open(tester);
      await tap(tester, find.text('Extrato').last);
      await tester.enterText(
        find.byKey(const Key('transactions-search')),
        'Pizza',
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TransactionsScreen)),
      );
      container.read(transactionFilterProvider.notifier)
        ..setAccounts({checking})
        ..setOrigin(TransactionOrigin.manual);
      await settle(tester);
      await tap(tester, find.text('Início'));

      if (door == 'T13') {
        await openFromHome(tester, 'Lazer');
        await tap(tester, find.text('Ver no Extrato'));
      } else {
        await tap(
          tester,
          find.descendant(
            of: find.byType(TrackedRow),
            matching: find.text('Lazer'),
          ),
        );
      }

      final search = tester.widget<TextField>(
        find.byKey(const Key('transactions-search')),
      );
      expect(search.controller!.text, isEmpty);
      final filter = container.read(transactionFilterProvider);
      expect(filter.query, isEmpty);
      expect(filter.accountIds, isEmpty);
      expect(filter.origin, isNull);
      expect(filter.categoryIds, {cat[SystemCategory.leisure]});
      expect(find.text(r'2 lançamentos · gastos R$ 70,00'), findsOneWidget);
      await unmountApp(tester);
    });
  }

  testWidgets('T02 "Entradas" é o botão, não o card de gastos', (tester) async {
    final handle = tester.ensureSemantics();
    await seedMass();
    await open(tester);

    expect(
      tester.getSemantics(find.byKey(const Key('home-income'))),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('home-income'))).label,
      startsWith('Entradas'),
    );
    expect(
      tester.getSemantics(find.text('Gastos em outubro · em andamento')),
      isSemantics(isButton: false, hasTapAction: false),
    );
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('T02 linha única de Por categoria é o botão, não o card', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await insert('Feira', -5000, category: SystemCategory.groceries);
    await open(tester);

    final row = tester.getSemantics(homeRow('Mercado'));
    expect(row, isSemantics(isButton: true, hasTapAction: true));
    expect(row.label, startsWith('Mercado'));
    expect(
      tester.getSemantics(find.text('Por categoria')),
      isSemantics(isButton: false, hasTapAction: false),
    );
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('R10.5 Barras: acompanhadas primeiro, com limite e sem gasto', (
    tester,
  ) async {
    await seedMass();
    await budget(SystemCategory.leisure, 45000);
    await budget(SystemCategory.shopping, 3000);
    await open(tester);
    await openAnalysis(tester, 'Lazer');
    await tap(tester, find.text('Barras'));

    final tops = [
      for (final name in [
        'Lazer',
        'Restaurantes e Delivery',
        'Compras',
        'Sem categoria',
        'Mercado',
      ])
        tester.getTopLeft(inside(bars, name)).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(
      find.descendant(
        of: bars,
        matching: find.byKey(const ValueKey('limit-mark')),
      ),
      findsNWidgets(2),
    );

    await tap(tester, find.byTooltip('Mês anterior'));
    await tap(tester, find.byTooltip('Mês anterior'));
    await tap(tester, find.byTooltip('Mês anterior'));
    expect(inside(bars, 'Lazer'), findsOneWidget);
    expect(inside(bars, r'R$ 0,00'), findsNWidgets(2));
    await unmountApp(tester);
  });

  testWidgets('T13 sobre o Início: trocar o mês e voltar não quebra', (
    tester,
  ) async {
    await seedMass();
    await open(tester);
    await openAnalysis(tester, 'Lazer');

    await tap(tester, find.byTooltip('Mês anterior'));
    expect(inside(donut, r'R$ 123,45'), findsNWidgets(2));
    expect(panel, findsNothing);

    await tap(tester, find.byTooltip('Voltar'));

    expect(tester.takeException(), isNull);
    expect(find.text('Setembro'), findsOneWidget);
    expect(find.text('Gastos em setembro · parcial'), findsOneWidget);
    expect(inside(find.byType(HomeScreen), r'R$ 123,45'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('T13 ao trocar o mês nenhum quadro mostra o mês anterior', (
    tester,
  ) async {
    await seedMass();
    await open(tester);
    await openAnalysis(tester, 'Lazer');

    await tester.tap(find.byTooltip('Mês anterior').last);
    await tester.pump();

    expect(find.text('Setembro'), findsOneWidget);
    expect(inside(donut, r'R$ 412,00'), findsNothing);
    expect(inside(panel, 'Cinemark'), findsNothing);
    await settle(tester);
    expect(inside(donut, r'R$ 123,45'), findsNWidgets(2));
    await unmountApp(tester);
  });

  testWidgets(
    'T13 a folha abre em Rosca e em Barras e fechar limpa a escolha',
    (tester) async {
      await seedMass();
      await open(tester);
      await openAnalysis(tester, 'Lazer');
      await tap(tester, inside(donut, 'Demais'));
      expect(inside(panel, 'Demais'), findsOneWidget);
      expectListed(['Pix ao João', 'Farmácia', 'Música']);
      expect(textOf(tester, const Key('category-total')), r'R$ 65,00');
      CategoryLine line(Finder chart, String name) =>
          tester.widget<CategoryLine>(
            find.ancestor(
              of: inside(chart, name),
              matching: find.byType(CategoryLine),
            ),
          );
      expect(line(donut, 'Demais').selected, isTrue);

      await closeEntries(tester);
      expect(line(donut, 'Demais').selected, isFalse);

      await tap(tester, find.text('Barras'));
      expect(panel, findsNothing);
      await tap(tester, inside(bars, 'Saúde'));
      expectListed(['Farmácia']);
      expect(line(bars, 'Saúde').selected, isTrue);
      await closeEntries(tester);
      expect(line(bars, 'Saúde').selected, isFalse);
      await unmountApp(tester);
    },
  );

  testWidgets('T13 dois toques seguidos abrem uma folha só', (tester) async {
    await seedMass();
    await open(tester);
    await openAnalysis(tester, 'Lazer');

    for (final name in ['Lazer', 'Demais']) {
      tester
          .widget<CategoryLine>(
            find.ancestor(
              of: inside(donut, name),
              matching: find.byType(CategoryLine),
            ),
          )
          .onTap();
    }
    await settle(tester);

    expectListed(['Cinemark', 'Ingresso estornado']);
    await closeEntries(tester);
    expect(donut, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T13 a folha vinda do Início abre uma vez só', (tester) async {
    await seedMass();
    await open(tester);
    await openAnalysis(tester, 'Lazer');

    await insert('Teatro', -1000, category: SystemCategory.leisure);
    await settle(tester);

    expect(inside(donut, r'R$ 80,00'), findsOneWidget);
    expect(panel, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T13 a folha aberta acompanha a mudança dos lançamentos', (
    tester,
  ) async {
    await seedMass();
    await open(tester);
    await openFromHome(tester, 'Lazer');

    await insert('Teatro', -1000, category: SystemCategory.leisure);
    await settle(tester);

    expect(inside(panel, 'Teatro'), findsOneWidget);
    expect(textOf(tester, const Key('category-total')), r'R$ 80,00');
    await unmountApp(tester);
  });

  testWidgets('T13 na folha só a lista rola', (tester) async {
    for (var i = 0; i < 30; i++) {
      await insert('Compra $i', -1000, category: SystemCategory.leisure);
    }
    await open(tester, width: 360);
    await openFromHome(tester, 'Lazer');
    tester.view.physicalSize = const Size(360 * 3, 640 * 3);
    await settle(tester);
    final total = find.byKey(const Key('category-total'));
    final button = find.text('Ver no Extrato');
    final before = (tester.getRect(total), tester.getRect(button));

    await tester.drag(
      find.descendant(of: panel, matching: find.byType(ListView)),
      const Offset(0, -300),
    );
    await settle(tester);

    expect(inside(panel, 'Compra 0'), findsNothing);
    expect((tester.getRect(total), tester.getRect(button)), before);
    expect(button.hitTestable(), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T13 excluir um de vários mantém a folha, com "Desfazer" ao '
      'alcance', (tester) async {
    await seedMass();
    await insert(
      'Teatro',
      -1000,
      category: SystemCategory.leisure,
      origin: TransactionOrigin.manual,
      status: ReconciliationStatus.awaiting,
    );
    await open(tester);
    await openFromHome(tester, 'Lazer');
    await tap(tester, inside(panel, 'Teatro'));

    await tap(tester, find.byTooltip('Excluir'));

    expect(inside(panel, 'Teatro'), findsNothing);
    expect(textOf(tester, const Key('category-total')), r'R$ 70,00');
    await tester.tap(find.text('Desfazer').hitTestable());
    await settle(tester);
    expect(inside(panel, 'Teatro'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T13 tocar num lançamento abre o detalhe e volta', (
    tester,
  ) async {
    await seedMass();
    await open(tester);
    await openFromHome(tester, 'Lazer');

    await tap(tester, inside(panel, 'Cinemark'));
    expect(find.byTooltip('Excluir'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tap(tester, find.byTooltip('Voltar'));
    expect(textOf(tester, const Key('category-total')), r'R$ 70,00');
    await unmountApp(tester);
  });

  testWidgets('R13.5 T13 no modo discreto não mostra valor nenhum', (
    tester,
  ) async {
    await seedMass();
    await open(tester);
    await tap(tester, find.byTooltip('Ocultar valores'));
    await openFromHome(tester, 'Lazer');

    final money = find.textContaining(RegExp(r'R\$ ?\d'));
    expect(panel, findsOneWidget);
    expect(money, findsNothing);
    await closeEntries(tester);
    await tap(tester, find.text('Barras'));
    expect(money, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T13 erro ao ler o mês mostra o erro, não o mês anterior', (
    tester,
  ) async {
    await seedMass();
    await open(
      tester,
      overrides: [
        monthLedgerProvider(
          YearMonth(2026, 8),
        ).overrideWith((ref) => Stream.error(StateError('falhou'))),
      ],
    );
    await openAnalysis(tester, 'Lazer');
    await tap(tester, find.byTooltip('Mês anterior'));
    await tap(tester, find.byTooltip('Mês anterior'));

    expect(find.text('Não foi possível carregar a análise.'), findsOneWidget);
    expect(donut, findsNothing);
    await tap(tester, find.byTooltip('Próximo mês'));
    expect(inside(donut, r'R$ 123,45'), findsNWidgets(2));
    await unmountApp(tester);
  });

  Finder segment(String label) => find.widgetWithText(InkWell, label);

  Rect segmentRect(WidgetTester tester, String label) =>
      tester.getRect(segment(label));

  final adjustButton = find.byKey(const Key('adjust-limits'));

  Future<void> openAdjustable(
    WidgetTester tester, {
    required double width,
    double scale = 1,
  }) async {
    await seedMass();
    await budget(SystemCategory.restaurants, 10000);
    await open(tester, width: width, scale: scale);
    await openAnalysis(tester, 'Lazer');
  }

  void expectHalves(
    WidgetTester tester,
    String left,
    String right,
    double width,
  ) {
    final first = segmentRect(tester, left);
    final second = segmentRect(tester, right);
    expect(first.width, moreOrLessEquals(second.width, epsilon: 0.5));
    expect(first.center.dy, second.center.dy);
    expect(first.left, moreOrLessEquals(22, epsilon: 0.5));
    expect(second.right, moreOrLessEquals(width - 22, epsilon: 0.5));
  }

  testWidgets('T13 em 360 dp os lados dividem a linha e o gráfico divide a '
      'seguinte com o ajuste', (tester) async {
    await openAdjustable(tester, width: 360);

    expectHalves(tester, 'Gastos', 'Entradas', 360);
    final donutOption = segmentRect(tester, 'Rosca');
    final barsOption = segmentRect(tester, 'Barras');
    final adjust = tester.getRect(adjustButton);
    expect(donutOption.center.dy, adjust.center.dy);
    expect(barsOption.center.dy, adjust.center.dy);
    expect(donutOption.left, moreOrLessEquals(22, epsilon: 0.5));
    expect(barsOption.right, lessThan(adjust.left));
    expect(adjust.right, moreOrLessEquals(340, epsilon: 0.5));
    expect(donutOption.top, greaterThan(segmentRect(tester, 'Gastos').bottom));
    for (final label in ['Gastos', 'Entradas', 'Rosca', 'Barras']) {
      expect(
        find.descendant(of: segment(label), matching: find.byType(Icon)),
        findsNothing,
        reason: label,
      );
    }
    await unmountApp(tester);
  });

  for (final (what, leave) in [
    ('em Entradas', find.text('Entradas')),
    ('no mês passado', find.byTooltip('Mês anterior')),
  ]) {
    testWidgets('T13 $what, sem ajuste, Rosca e Barras ocupam a linha', (
      tester,
    ) async {
      await openAdjustable(tester, width: 360);

      await tap(tester, leave);

      expect(adjustButton, findsNothing);
      expectHalves(tester, 'Rosca', 'Barras', 360);
      await unmountApp(tester);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('T13 em 320 dp a $scale os controles não se cortam', (
      tester,
    ) async {
      await openAdjustable(tester, width: 320, scale: scale);

      expect(tester.takeException(), isNull);
      expectHalves(tester, 'Gastos', 'Entradas', 320);
      for (final label in ['Gastos', 'Entradas', 'Rosca', 'Barras']) {
        expectWholeWords(tester, find.text(label), label);
        expect(
          segmentRect(tester, label).height,
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
      expectWholeWords(
        tester,
        find.text('Ajustar limites'),
        'Ajustar limites',
        inOneLine: const ['Ajustar limites'],
      );
      final adjust = tester.getRect(adjustButton);
      expect(adjust.height, greaterThanOrEqualTo(48));
      expect(adjust.right, lessThanOrEqualTo(300.5));
      expect(adjust.top, greaterThan(segmentRect(tester, 'Rosca').bottom));
      await unmountApp(tester);
    });
  }

  testWidgets('T13 o segmento escolhido se destaca por fundo e peso', (
    tester,
  ) async {
    await seedMass();
    await open(tester);
    await openAnalysis(tester, 'Lazer');
    final surface = tester.element(find.text('Gastos')).colors.surface1;

    for (final (label, color, weight) in [
      ('Gastos', surface, FontWeight.w600),
      ('Entradas', Colors.transparent, FontWeight.w500),
    ]) {
      final material = find
          .ancestor(of: find.text(label), matching: find.byType(Material))
          .first;
      expect(tester.widget<Material>(material).color, color, reason: label);
      expect(
        tester.widget<Text>(find.text(label)).style!.fontWeight,
        weight,
        reason: label,
      );
    }
    await unmountApp(tester);
  });

  testWidgets('T13 os segmentos têm 48 dp e anunciam o escolhido', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await seedMass();
    await open(tester);
    await openAnalysis(tester, 'Lazer');

    for (final (label, selected) in [
      ('Gastos', true),
      ('Entradas', false),
      ('Rosca', true),
      ('Barras', false),
    ]) {
      final target = find.bySemanticsLabel(label);
      expect(
        tester.getSemantics(target),
        isSemantics(
          isButton: true,
          hasSelectedState: true,
          isSelected: selected,
          hasTapAction: true,
        ),
        reason: label,
      );
      final ink = find.ancestor(
        of: find.text(label),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(ink).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(ink).width, greaterThanOrEqualTo(48));
    }
    handle.dispose();
    await unmountApp(tester);
  });

  for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (412.0, 1.0)]) {
    testWidgets('T13 em $width dp a $scale os textos principais se leem', (
      tester,
    ) async {
      final long = await AccountsRepository(db).create(
        name: 'Banco do Brasil Conta Corrente Conjunta',
        institution: Institution.bancoDoBrasil,
        kind: AccountKind.checking,
        now: DateTime.utc(2026),
      );
      await insert(
        'Supermercado Central',
        -123456789,
        category: SystemCategory.restaurants,
        account: long,
      );
      await open(tester, width: width, height: 4000, scale: scale);
      await openFromHome(tester, 'Restaurantes e Delivery');

      expect(tester.takeException(), isNull);
      for (final label in [
        'Gastos',
        'Entradas',
        'Rosca',
        'Barras',
        'Restaurantes',
        'Supermercado',
        'Ver no Extrato',
      ]) {
        final found = find.textContaining(label).last;
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: found, matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
        final start = paragraph.text.toPlainText().indexOf(label);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + label.length),
        );
        expect(boxes.map((b) => b.top).toSet(), hasLength(1), reason: label);
      }
      void expectOneLine(Key key) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.byKey(key), matching: find.byType(RichText)),
        );
        final text = paragraph.text.toPlainText();
        expect(text, r'R$ 1.234.567,89');
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        );
        expect(boxes.map((b) => b.top).toSet(), hasLength(1), reason: '$key');
        expect(tester.getRect(find.byKey(key)).right, lessThanOrEqualTo(width));
      }

      expectOneLine(const Key('category-total'));
      final button = find.widgetWithText(TextButton, 'Ver no Extrato');
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await closeEntries(tester);
      await tap(tester, find.text('Barras'));
      expectOneLine(const Key('analysis-total'));
      await unmountApp(tester);
    });
  }
}
