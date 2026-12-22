import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';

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
    ReconciliationStatus? status = ReconciliationStatus.awaiting,
    String? reconciledWith,
    SystemCategory category = SystemCategory.leisure,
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
          type: TransactionType.purchase,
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
    await tester.tap(find.text('Transações').last);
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
      expect(chip('Mês'), findsNothing, reason: 'o chip mostra o mês em curso');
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

    testWidgets('o mês vem curto e o nome comprido não alarga o chip', (
      tester,
    ) async {
      await AccountsRepository(db).create(
        name: 'Cartão de crédito com um nome bem comprido mesmo',
        institution: Institution.other,
        kind: AccountKind.creditCard,
        now: DateTime.utc(2026),
      );
      await openTransactions(tester);
      expect(chip('Out 2026'), findsOneWidget);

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

    expect(find.text('Transações'), findsWidgets);
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Livro'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('seleção múltipla: excluir pede confirmação e apaga', (
    tester,
  ) async {
    await openTransactions(tester);

    await tester.longPress(find.text('Pizza'));
    await settle(tester);
    expect(find.text('1 selecionado'), findsOneWidget);

    await tester.tap(find.byTooltip('Excluir'));
    await settle(tester);
    expect(find.text('Excluir 1 lançamento?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await settle(tester);

    expect(find.text('Pizza'), findsNothing);
    expect(find.text('1 selecionado'), findsNothing);
    final left = await db.select(db.transactions).get();
    expect(left.map((r) => r.id), isNot(contains('m2')));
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
}
