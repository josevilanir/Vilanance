import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/transactions/application/transaction_filter.dart';
import 'package:vilanance/transactions/application/transactions_list_providers.dart';
import 'package:vilanance/transactions/presentation/list/transactions_screen.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late String card;
  late Map<SystemCategory, String> cat;

  Future<void> insert(
    String id,
    String description,
    int cents, {
    int day = 12,
    TransactionOrigin origin = TransactionOrigin.manual,
    TransactionType type = TransactionType.purchase,
    ReconciliationStatus? status = ReconciliationStatus.awaiting,
    String? reconciledWith,
    SystemCategory? category = SystemCategory.leisure,
    RecordStatus record = RecordStatus.confirmed,
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: card,
          origin: origin,
          purchaseDate: DateTime.utc(2026, 10, day),
          competence: YearMonth(2026, 10),
          cleanDescription: description,
          amountCents: cents,
          type: type,
          categoryId: Value(cat[category]),
          recordStatus: record,
          reconciliationStatus: Value(
            origin == TransactionOrigin.manual ? status : null,
          ),
          reconciledWithId: Value(reconciledWith),
          createdAt: testToday,
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    cat = await CategoriesRepository(db).systemIds();
    await insert(
      'm1',
      'Cinema',
      -8000,
      status: ReconciliationStatus.reconciled,
      reconciledWith: 'i1',
    );
    await insert('i1', 'Cinemark', -8000, origin: TransactionOrigin.imported);
    await insert(
      'm2',
      'Pizza',
      -4500,
      category: SystemCategory.restaurants,
      day: 10,
    );
    await insert(
      'm3',
      'Livro',
      -6000,
      category: SystemCategory.shopping,
      status: ReconciliationStatus.notFound,
      day: 10,
    );
    await insert('s1', 'Staging', -9999, record: RecordStatus.staging);
  });

  Future<void> openTransactions(WidgetTester tester) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Extrato').last);
    await settle(tester);
  }

  testWidgets('T03 agrupa por dia, mostra etiquetas e esconde staging e '
      'o manual absorvido', (tester) async {
    await openTransactions(tester);

    expect(find.text('SEGUNDA, 12 DE OUTUBRO'), findsOneWidget);
    expect(find.text('SÁBADO, 10 DE OUTUBRO'), findsOneWidget);
    expect(find.text('Cinemark'), findsOneWidget);
    expect(find.byIcon(Icons.link_rounded), findsOneWidget);
    expect(find.text('Cinema'), findsNothing, reason: 'R11.6');
    expect(find.text('Staging'), findsNothing, reason: 'R4.3');
    expect(find.textContaining('Aguardando fatura'), findsOneWidget);
    expect(find.textContaining('Não encontrado'), findsOneWidget);
    expect(find.text(r'-R$ 105,00'), findsOneWidget, reason: 'total do dia 10');
    await unmountApp(tester);
  });

  testWidgets('busca filtra pela descrição', (tester) async {
    await openTransactions(tester);

    await tester.enterText(find.byKey(const Key('transactions-search')), 'piz');
    await settle(tester);

    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Livro'), findsNothing);
    await unmountApp(tester);
  });

  group('T03 Mais filtros', () {
    Finder chip(String label) => find.widgetWithText(FilterChip, label);

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await settle(tester);
    }

    testWidgets('Tipo, Origem e Conciliação ficam só dentro dele', (
      tester,
    ) async {
      await openTransactions(tester);

      expect(tester.getTopLeft(find.byType(FilterChip).first).dx, 16);
      expect(chip('Out 2026'), findsNothing, reason: 'o mês fica no cabeçalho');
      expect(chip('Conta'), findsOneWidget);
      expect(chip('Categoria'), findsOneWidget);
      expect(chip('Mais filtros'), findsOneWidget);
      for (final label in ['Tipo', 'Origem', 'Conciliação']) {
        expect(chip(label), findsNothing);
      }

      await tapAndSettle(tester, chip('Mais filtros'));
      for (final label in ['Tipo', 'Origem', 'Conciliação']) {
        expect(find.text(label), findsOneWidget);
      }
      await unmountApp(tester);
    });

    testWidgets('o nome comprido não alarga o chip', (tester) async {
      await AccountsRepository(db).create(
        name: 'Cartão de crédito com um nome bem comprido mesmo',
        institution: Institution.other,
        kind: AccountKind.creditCard,
        now: DateTime.utc(2026),
      );
      await openTransactions(tester);

      await tapAndSettle(tester, chip('Conta'));
      await tapAndSettle(
        tester,
        find.text('Cartão de crédito com um nome bem comprido mesmo'),
      );
      final account = chip('Cartão de crédito com um nome bem comprido mesmo');
      expect(tester.getSize(account).width, lessThanOrEqualTo(200));
      await unmountApp(tester);
    });

    testWidgets('em pouca altura, a barra rola e a lista continua na tela', (
      tester,
    ) async {
      await openTransactions(tester);
      // Como com o teclado aberto: sobra pouco para a barra e a lista.
      tester.view.physicalSize = const Size(360 * 3, 300 * 3);
      await settle(tester);

      final list = find.ancestor(
        of: find.text('Pizza', skipOffstage: false),
        matching: find.byType(ListView),
      );
      expect(tester.getSize(list).height, greaterThan(40));
      await unmountApp(tester);
    });

    testWidgets('escolher filtra a lista, conta no chip e dá para limpar', (
      tester,
    ) async {
      await openTransactions(tester);

      await tapAndSettle(tester, chip('Mais filtros'));
      await tapAndSettle(tester, find.text('Conciliação'));
      await tapAndSettle(tester, find.text('Não encontrado').last);

      expect(find.text('Livro'), findsOneWidget);
      expect(find.text('Pizza'), findsNothing);
      expect(chip('Mais filtros (1)'), findsOneWidget);

      await tapAndSettle(tester, chip('Mais filtros (1)'));
      await tapAndSettle(tester, find.text('Conciliação: Não encontrado'));
      await tapAndSettle(tester, find.text('Todas'));

      expect(find.text('Pizza'), findsOneWidget);
      expect(chip('Mais filtros'), findsOneWidget);
      await unmountApp(tester);
    });
  });

  testWidgets('tocar categoria no Início abre T03 filtrada', (tester) async {
    await pumpApp(tester, db);

    await tester.ensureVisible(find.text('Restaurantes e Delivery').first);
    await settle(tester);
    await tester.tap(find.text('Restaurantes e Delivery').first);
    await settle(tester);

    expect(find.text('Extrato'), findsWidgets);
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Livro'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets(
    'R9.13 um selecionado exclui sem diálogo e "Desfazer" devolve após fechar a seleção',
    (tester) async {
      await openTransactions(tester);

      await tester.longPress(find.text('Pizza'));
      await settle(tester);
      expect(find.text('1 selecionado'), findsOneWidget);

      await tester.tap(find.byTooltip('Excluir'));
      await settle(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('1 selecionado'), findsNothing);
      expect(find.text('Pizza'), findsNothing);
      expect(
        (await db.select(db.transactions).get()).map((r) => r.id),
        isNot(contains('m2')),
      );
      expect(find.text('Lançamento excluído'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('1 selecionado'), findsNothing);
      expect(find.text('Pizza'), findsOneWidget);
      expect(
        (await db.select(db.transactions).get()).map((r) => r.id),
        contains('m2'),
      );
      await unmountApp(tester);
    },
  );

  testWidgets('R9.13 vários selecionados mantêm o diálogo ao excluir', (
    tester,
  ) async {
    await openTransactions(tester);

    await tester.longPress(find.text('Pizza'));
    await settle(tester);
    await tester.tap(find.text('Livro'));
    await settle(tester);
    expect(find.text('2 selecionados'), findsOneWidget);

    await tester.tap(find.byTooltip('Excluir'));
    await settle(tester);
    expect(find.text('Excluir 2 lançamentos?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await settle(tester);

    expect(find.text('Pizza'), findsNothing);
    expect(find.text('Livro'), findsNothing);
    expect(find.text('2 selecionados'), findsNothing);
    final left = (await db.select(db.transactions).get()).map((r) => r.id);
    expect(left, isNot(contains('m2')));
    expect(left, isNot(contains('m3')));
    await unmountApp(tester);
  });

  testWidgets(
    'R7.6 seleção filtra categorias pela natureza comum e avisa na mistura',
    (tester) async {
      await insert(
        'e1',
        'Freela',
        50000,
        day: 10,
        type: TransactionType.income,
        category: SystemCategory.freelance,
      );
      await openTransactions(tester);

      await tester.longPress(find.text('Pizza'));
      await settle(tester);
      await tester.tap(find.text('Freela'));
      await settle(tester);
      expect(find.text('2 selecionados'), findsOneWidget);

      await tester.tap(find.byTooltip('Trocar categoria'));
      await settle(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Selecione só gastos ou só entradas'), findsOneWidget);
      expect(find.text('2 selecionados'), findsOneWidget);

      await tester.tap(find.text('Freela'));
      await settle(tester);
      await tester.tap(find.text('Livro'));
      await settle(tester);
      expect(find.text('2 selecionados'), findsOneWidget);

      await tester.tap(find.byTooltip('Trocar categoria'));
      await settle(tester);
      final sheet = find.byType(BottomSheet);
      await tester.drag(
        find.descendant(of: sheet, matching: find.byType(ListView)),
        const Offset(0, -1500),
      );
      await settle(tester);
      expect(
        find.descendant(of: sheet, matching: find.text('Salário')),
        findsNothing,
      );
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Outros')),
      );
      await settle(tester);

      expect(find.text('2 selecionados'), findsNothing);
      await tester.longPress(find.text('Freela'));
      await settle(tester);
      await tester.tap(find.byTooltip('Trocar categoria'));
      await settle(tester);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Restaurantes e Delivery'),
        ),
        findsNothing,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Salário'),
        ),
      );
      await settle(tester);

      final rows = {
        for (final r in await db.select(db.transactions).get()) r.id: r,
      };
      expect(rows['m2']!.categoryId, cat[SystemCategory.other]);
      expect(rows['m3']!.categoryId, cat[SystemCategory.other]);
      expect(rows['e1']!.categoryId, cat[SystemCategory.salary]);
      await unmountApp(tester);
    },
  );

  testWidgets('trocar o mês não passa por spinner nem por lista vazia', (
    tester,
  ) async {
    await openTransactions(tester);

    await tester.tap(find.byTooltip('Mês anterior'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('SEGUNDA, 12 DE OUTUBRO'), findsOneWidget);
    expect(find.text('Nenhum lançamento encontrado.'), findsNothing);
    await settle(tester);
    expect(find.text('SEGUNDA, 12 DE OUTUBRO'), findsNothing);
    expect(find.text('Nenhum lançamento encontrado.'), findsOneWidget);

    await tester.tap(find.byTooltip('Próximo mês'));
    await tester.pump();
    expect(find.text('Nenhum lançamento encontrado.'), findsNothing);
    await settle(tester);
    expect(find.text('Pizza'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('erro ao ler o mês novo mostra o erro, não o mês anterior', (
    tester,
  ) async {
    await pumpApp(
      tester,
      db,
      overrides: [
        monthRowsProvider(
          YearMonth(2026, 9),
        ).overrideWith((ref) => Stream.error(StateError('falhou'))),
      ],
    );
    await tester.tap(find.text('Extrato').last);
    await settle(tester);

    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);

    expect(
      find.text('Não foi possível carregar os lançamentos.'),
      findsOneWidget,
    );
    expect(find.text('Pizza'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('tocar numa linha abre o detalhe', (tester) async {
    await openTransactions(tester);

    await tester.tap(find.text('Pizza'));
    await settle(tester);

    expect(find.text('EDITÁVEL'), findsOneWidget);
    expect(find.text('Aguardando a fatura do Nubank Cartão'), findsOneWidget);
    await unmountApp(tester);
  });

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(
        tester.element(find.byType(TransactionsScreen)),
      );

  testWidgets('T03 mudar qualquer filtro limpa a seleção múltipla', (
    tester,
  ) async {
    await openTransactions(tester);
    final container = containerOf(tester);
    final filter = container.read(transactionFilterProvider.notifier);
    final changes = <String, void Function()>{
      'busca': () => filter.setQuery('i'),
      'conta': () => filter.toggleAccount(card),
      'categoria': () => filter.toggleCategory(null),
      'contas': () => filter.setAccounts({card, 'outra'}),
      'categorias': () => filter.setCategories({cat[SystemCategory.leisure]}),
      'lado': () => filter.setSegment(KindSegment.expense),
      'transferências': () => filter.setTransfersOnly(true),
      'origem': () => filter.setOrigin(TransactionOrigin.manual),
      'situação': () => filter.setReconciliation(ReconciliationFilter.awaiting),
      'limpar': filter.clearFilters,
    };
    for (final change in changes.entries) {
      container.read(selectionProvider.notifier).toggle('m2');
      change.value();
      await settle(tester);
      expect(container.read(selectionProvider), isEmpty, reason: change.key);
    }

    filter.setCategories({cat[SystemCategory.leisure]});
    container.read(selectionProvider.notifier).toggle('m2');
    filter.setCategories({cat[SystemCategory.leisure]});
    filter.setSegment(KindSegment.all);
    await settle(tester);
    expect(container.read(selectionProvider), {'m2'}, reason: 'nada mudou');
    await unmountApp(tester);
  });

  testWidgets(
    'T03 dois toques sem quadro no meio somam, e tocar de novo tira',
    (tester) async {
      await openTransactions(tester);
      final container = containerOf(tester);
      final filter = container.read(transactionFilterProvider.notifier);

      filter
        ..toggleCategory(cat[SystemCategory.leisure])
        ..toggleCategory(null);
      expect(container.read(transactionFilterProvider).categoryIds, {
        cat[SystemCategory.leisure],
        null,
      });
      filter.toggleCategory(null);
      expect(container.read(transactionFilterProvider).categoryIds, {
        cat[SystemCategory.leisure],
      });
      await unmountApp(tester);
    },
  );

  testWidgets('T03 Conferir e a situação da conciliação se excluem', (
    tester,
  ) async {
    await openTransactions(tester);
    final container = containerOf(tester);
    final filter = container.read(transactionFilterProvider.notifier);
    TransactionFilter current() => container.read(transactionFilterProvider);

    filter
      ..setReconciliation(ReconciliationFilter.notFound)
      ..setSegment(KindSegment.review);
    expect(current().reconciliation, isNull);
    expect(current().segment, KindSegment.review);

    filter.setReconciliation(ReconciliationFilter.reconciled);
    expect(current().segment, KindSegment.all);
    expect(current().reconciliation, ReconciliationFilter.reconciled);

    filter
      ..setSegment(KindSegment.expense)
      ..setReconciliation(ReconciliationFilter.awaiting);
    expect(current().segment, KindSegment.expense);
    await unmountApp(tester);
  });

  testWidgets('R11.9 Conferir pela tela traz o importado sem par de categoria '
      'acompanhada, sem o Uber', (tester) async {
    await insert('i2', 'Show', -3000, origin: TransactionOrigin.imported);
    await insert(
      'i3',
      'Uber',
      -2000,
      origin: TransactionOrigin.imported,
      category: SystemCategory.transport,
    );
    await openTransactions(tester);

    await tester.tap(find.widgetWithText(FilterChip, 'Mais filtros'));
    await settle(tester);
    await tester.tap(find.text('Tipo'));
    await settle(tester);
    await tester.tap(find.text('Conferir'));
    await settle(tester);

    expect(find.text('Show'), findsOneWidget);
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Livro'), findsOneWidget);
    expect(find.text('Uber'), findsNothing);
    expect(find.text('Cinemark'), findsNothing);
    final list = await containerOf(
      tester,
    ).read(transactionGroupsProvider.future);
    expect(list.reviewCount, 3);
    await unmountApp(tester);
  });

  testWidgets('T13 abre o Extrato num mês com lado e várias categorias', (
    tester,
  ) async {
    await insert('u1', 'Avulso', -700, category: null);
    await openTransactions(tester);
    final container = containerOf(tester);

    container
        .read(transactionFilterProvider.notifier)
        .show(
          YearMonth(2026, 10),
          segment: KindSegment.expense,
          categoryIds: {cat[SystemCategory.restaurants], null},
        );
    await settle(tester);

    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Avulso'), findsOneWidget);
    expect(find.text('Livro'), findsNothing);
    expect(find.widgetWithText(FilterChip, '2 categorias'), findsOneWidget);
    await unmountApp(tester);
  });
}
