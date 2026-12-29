import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/months/application/selected_month_provider.dart';
import 'package:vilanance/settings/application/settings_providers.dart';
import 'package:vilanance/transactions/application/transaction_filter.dart';
import 'package:vilanance/transactions/application/transactions_list_providers.dart';
import 'package:vilanance/transactions/presentation/list/category_filter_row.dart';
import 'package:vilanance/transactions/presentation/list/category_filter_tile.dart';
import 'package:vilanance/transactions/presentation/list/kind_segments.dart';
import 'package:vilanance/transactions/presentation/list/result_strip.dart';
import 'package:vilanance/transactions/presentation/list/transactions_screen.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String card;
  late Map<SystemCategory, String> cat;

  Future<void> insert(
    String id,
    String description,
    int cents, {
    int day = 12,
    int month = 10,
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
          purchaseDate: DateTime.utc(2026, month, day),
          competence: YearMonth(2026, month),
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

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(
        tester.element(find.byType(TransactionsScreen)),
      );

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

  Finder inside(Type type, String label) =>
      find.descendant(of: find.byType(type), matching: find.text(label));
  Finder segment(String label) => inside(KindSegments, label);
  Finder categoryTile(String label) => inside(CategoryFilterRow, label);
  Finder inSheet(String label) => inside(BottomSheet, label);
  final advanced = find.byKey(const Key('transactions-advanced'));

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  final kindPill = find.byKey(const Key('kind-pill'));

  Future<void> pickSegment(WidgetTester tester, String label) async {
    await tapAndSettle(tester, kindPill);
    await tapAndSettle(tester, segment(label));
    expect(kindPill, findsOneWidget, reason: 'recolhe ao escolher');
  }

  Future<void> closeSheet(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await settle(tester);
  }

  void expectSelected(WidgetTester tester, Finder finder, bool selected) =>
      expect(
        tester.getSemantics(finder),
        isSemantics(isSelected: selected, isButton: true),
        reason: finder.toString(),
      );

  testWidgets('T03 os segmentos filtram e anunciam o escolhido', (
    tester,
  ) async {
    await insert(
      'e1',
      'Freela',
      50000,
      type: TransactionType.income,
      category: SystemCategory.freelance,
    );
    await openTransactions(tester);

    expect(segment('Tudo'), findsOneWidget);
    expect(segment('Gastos'), findsNothing);
    await tapAndSettle(tester, kindPill);
    expect(kindPill, findsNothing);
    expectSelected(tester, segment('Tudo'), true);
    expectSelected(tester, segment('Gastos'), false);
    expect(segment('1'), findsOneWidget, reason: 'contador de Conferir');
    await tapAndSettle(tester, segment('Tudo'));

    await pickSegment(tester, 'Entradas');
    expect(segment('Entradas'), findsOneWidget);
    expect(segment('Tudo'), findsNothing);
    expect(find.text('Freela'), findsOneWidget);
    expect(find.text('Pizza'), findsNothing);
    expect(find.text(r'1 lançamento · entradas R$ 500,00'), findsOneWidget);

    await pickSegment(tester, 'Gastos');
    expect(find.text('Freela'), findsNothing);
    expect(find.text(r'3 lançamentos · gastos R$ 185,00'), findsOneWidget);

    await pickSegment(tester, 'Conferir');
    expect(find.text('Cinemark'), findsNothing);
    expect(find.text('Pizza'), findsNothing);
    expect(find.text('Livro'), findsOneWidget);

    await pickSegment(tester, 'Tudo');
    expect(find.text(r'4 lançamentos · gastos R$ 185,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T03 a pílula recolhida é botão, diz o tipo e só mostra o '
      'contador com pendência', (tester) async {
    final semantics = tester.ensureSemantics();
    await openTransactions(tester);

    expect(segment('1'), findsOneWidget);
    expect(
      tester.getSemantics(kindPill),
      isSemantics(
        label: 'Tipo: Tudo, 1 para conferir',
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: false,
      ),
    );
    final strip = inside(ResultStrip, r'3 lançamentos · gastos R$ 185,00');
    expect(
      (tester.getCenter(strip).dy - tester.getCenter(kindPill).dy).abs(),
      lessThan(1),
    );

    await tapAndSettle(tester, kindPill);
    expect(
      tester.getSemantics(segment('Tudo')),
      isSemantics(isSelected: true, hasExpandedState: true, isExpanded: true),
    );
    await tapAndSettle(tester, segment('Tudo'));

    await (db.delete(db.transactions)..where((t) => t.id.equals('m3'))).go();
    await settle(tester);
    expect(segment('1'), findsNothing);
    expect(
      tester.getSemantics(kindPill),
      isSemantics(label: 'Tipo: Tudo', isButton: true),
    );
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('T03 as categorias somam na fileira e "Todas" limpa', (
    tester,
  ) async {
    await insert('u1', 'Avulso', -700, category: null);
    await openTransactions(tester);
    expectSelected(tester, categoryTile('Todas'), true);

    await tapAndSettle(tester, categoryTile('Restaurantes e Delivery'));
    await tapAndSettle(tester, categoryTile('Sem categoria'));

    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Avulso'), findsOneWidget);
    expect(find.text('Livro'), findsNothing);
    expectSelected(tester, categoryTile('Restaurantes e Delivery'), true);
    expectSelected(tester, categoryTile('Sem categoria'), true);
    expectSelected(tester, categoryTile('Compras'), false);
    expectSelected(tester, categoryTile('Todas'), false);
    expect(
      find.descendant(
        of: find.byType(CategoryFilterRow),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsNWidgets(2),
    );

    await tapAndSettle(tester, categoryTile('Sem categoria'));
    expect(find.text('Avulso'), findsNothing);
    expect(find.text('Pizza'), findsOneWidget);

    await tapAndSettle(tester, categoryTile('Todas'));
    expect(find.text('Livro'), findsOneWidget);
    expectSelected(tester, categoryTile('Todas'), true);
    await unmountApp(tester);
  });

  testWidgets('T03 dois toques nas fileiras sem quadro no meio somam', (
    tester,
  ) async {
    final wallet = await AccountsRepository(db).create(
      name: 'Conta BB',
      institution: Institution.bancoDoBrasil,
      kind: AccountKind.checking,
      now: DateTime.utc(2026, 2),
    );
    await openTransactions(tester);

    await tester.tap(categoryTile('Todas'));
    await tapAndSettle(tester, advanced);
    await tester.tap(inSheet('Nubank Cartão'));
    await tester.tap(inSheet('Conta BB'));
    await settle(tester);

    final filter = containerOf(tester).read(transactionFilterProvider);
    expect(filter.accountIds, {card, wallet});
    expectSelected(tester, inSheet('Nubank Cartão'), true);
    expectSelected(tester, inSheet('Conta BB'), true);
    expectSelected(tester, inSheet('Todas as contas'), false);

    await tester.tap(inSheet('Conta BB'));
    await tester.tap(inSheet('Conta BB'));
    await settle(tester);
    expect(containerOf(tester).read(transactionFilterProvider).accountIds, {
      card,
      wallet,
    });

    await tapAndSettle(tester, inSheet('Todas as contas'));
    expectSelected(tester, inSheet('Todas as contas'), true);
    await closeSheet(tester);

    final names = tester
        .widgetList<CategoryFilterTile>(find.byType(CategoryFilterTile))
        .map((tile) => tile.label)
        .toList();
    await tester.tap(categoryTile(names[1]));
    await tester.tap(categoryTile(names[2]));
    await settle(tester);
    expect(
      containerOf(tester).read(transactionFilterProvider).categoryIds,
      hasLength(2),
    );
    expectSelected(tester, categoryTile(names[1]), true);
    expectSelected(tester, categoryTile(names[2]), true);
    await unmountApp(tester);
  });

  testWidgets('T03 categoria e conta arquivadas em filtro continuam à vista', (
    tester,
  ) async {
    await (db.update(db.categories)
          ..where((c) => c.id.equals(cat[SystemCategory.restaurants]!)))
        .write(const CategoriesCompanion(archived: Value(true)));
    final old = await AccountsRepository(db).create(
      name: 'Cartão antigo',
      institution: Institution.other,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 2),
    );
    await (db.update(db.accounts)..where((a) => a.id.equals(old))).write(
      const AccountsCompanion(archived: Value(true)),
    );
    await openTransactions(tester);
    expect(categoryTile('Restaurantes e Delivery'), findsNothing);
    await tapAndSettle(tester, advanced);
    expect(inSheet('Nubank Cartão'), findsOneWidget);
    expect(inSheet('Cartão antigo'), findsNothing);

    containerOf(tester).read(transactionFilterProvider.notifier)
      ..toggleCategory(cat[SystemCategory.restaurants])
      ..toggleAccount(old);
    await settle(tester);

    expectSelected(tester, categoryTile('Restaurantes e Delivery'), true);
    expectSelected(tester, inSheet('Cartão antigo'), true);
    await unmountApp(tester);
  });

  testWidgets('T03 filtro vindo de fora rola a fileira até a categoria', (
    tester,
  ) async {
    await openTransactions(tester);

    containerOf(tester)
        .read(transactionFilterProvider.notifier)
        .show(YearMonth(2026, 10), categoryIds: {null});
    await settle(tester);

    final tile = tester.getRect(categoryTile('Sem categoria'));
    expect(tile.left, greaterThanOrEqualTo(0));
    expect(tile.right, lessThanOrEqualTo(412));
    await unmountApp(tester);
  });

  testWidgets('T03 a folha de avançados marca o neutro, filtra e avisa', (
    tester,
  ) async {
    await openTransactions(tester);
    expect(
      find.descendant(of: advanced, matching: find.text('1')),
      findsNothing,
    );

    await tapAndSettle(tester, advanced);
    for (final title in ['Contas', 'Origem', 'Situação', 'Transferências']) {
      expect(inSheet(title), findsOneWidget);
    }
    for (final neutral in [
      'Todas as contas',
      'Todas as origens',
      'Todas as situações',
      'Mostrar tudo',
    ]) {
      await tester.ensureVisible(inSheet(neutral));
      await settle(tester);
      expectSelected(tester, inSheet(neutral), true);
    }

    await tapAndSettle(tester, inSheet('Não encontrado'));
    expectSelected(tester, inSheet('Não encontrado'), true);
    await tapAndSettle(tester, inSheet('Lançados por mim'));
    await tapAndSettle(tester, inSheet('Nubank Cartão'));
    expectSelected(tester, inSheet('Todas as contas'), false);
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await settle(tester);

    expect(find.text('Livro'), findsOneWidget);
    expect(find.text('Pizza'), findsNothing);
    expect(
      find.descendant(of: advanced, matching: find.text('3')),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(advanced),
      isSemantics(label: 'Filtros avançados, 3 ativos', isButton: true),
    );

    await pickSegment(tester, 'Conferir');
    expect(
      containerOf(tester).read(transactionFilterProvider).reconciliation,
      isNull,
    );
    await tapAndSettle(tester, advanced);
    expectSelected(tester, inSheet('Todas as situações'), true);
    await tapAndSettle(tester, inSheet('Só transferências'));
    expect(
      containerOf(tester).read(transactionFilterProvider).transfersOnly,
      isTrue,
    );
    await unmountApp(tester);
  });

  testWidgets('T03 "Limpar filtros" limpa também a busca, sem mudar o mês', (
    tester,
  ) async {
    await openTransactions(tester);
    expect(find.text('Limpar filtros'), findsNothing);
    await tapAndSettle(tester, find.byTooltip('Mês anterior'));
    await tapAndSettle(tester, find.byTooltip('Mês anterior'));
    await tapAndSettle(tester, find.byTooltip('Próximo mês'));
    await insert('set', 'Feira', -1000, month: 9);
    await settle(tester);

    await tester.enterText(find.byKey(const Key('transactions-search')), 'zzz');
    await settle(tester);
    expect(find.text('Nada com esses filtros'), findsOneWidget);
    expect(find.text('Nenhum lançamento neste mês.'), findsNothing);
    expect(find.text(r'0 lançamentos · gastos R$ 0,00'), findsOneWidget);

    await tapAndSettle(tester, find.text('Limpar filtros'));

    expect(find.text('zzz'), findsNothing);
    expect(find.text('Limpar filtros'), findsNothing);
    expect(find.text('Feira'), findsOneWidget);
    expect(containerOf(tester).read(selectedMonthProvider), YearMonth(2026, 9));
    expect(
      containerOf(tester).read(transactionFilterProvider),
      TransactionFilter(),
    );
    await unmountApp(tester);
  });

  testWidgets('T03 mês sem lançamentos não culpa o filtro', (tester) async {
    await openTransactions(tester);
    await pickSegment(tester, 'Gastos');
    await tapAndSettle(tester, find.byTooltip('Mês anterior'));

    expect(find.text('Nenhum lançamento neste mês.'), findsOneWidget);
    expect(find.text('Nada com esses filtros'), findsNothing);
    expect(find.text('Limpar filtros'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T03 tocar no número de avançados abre a folha', (tester) async {
    await openTransactions(tester);
    containerOf(
      tester,
    ).read(transactionFilterProvider.notifier).setTransfersOnly(true);
    await settle(tester);

    await tester.tapAt(
      tester.getCenter(find.descendant(of: advanced, matching: find.text('1'))),
    );
    await settle(tester);
    expect(inSheet('Origem'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T03 a seleção solta o lançamento que saiu da lista', (
    tester,
  ) async {
    await openTransactions(tester);
    await tester.longPress(find.text('Pizza'));
    await settle(tester);
    await tapAndSettle(tester, find.text('Livro'));
    expect(find.text('2 selecionados'), findsOneWidget);

    await tapAndSettle(tester, find.text('Início'));
    await (db.delete(db.transactions)..where((t) => t.id.equals('m2'))).go();
    await settle(tester);
    await tapAndSettle(tester, find.text('Extrato').last);
    expect(tester.takeException(), isNull);
    expect(find.text('Pizza'), findsNothing);
    expect(find.text('1 selecionado'), findsOneWidget);

    await (db.delete(db.transactions)..where((t) => t.id.equals('m3'))).go();
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(containerOf(tester).read(selectionProvider), isEmpty);
    expect(find.text('Limpar filtros'), findsNothing);
    expect(find.byKey(const Key('bottom-bar-launch')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T03 a faixa respeita o modo discreto', (tester) async {
    await pumpApp(
      tester,
      db,
      overrides: [discreetModeProvider.overrideWithValue(true)],
    );
    await tapAndSettle(tester, find.text('Extrato').last);

    expect(find.text(r'3 lançamentos · gastos R$ ••••'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T03 a faixa não mostra o mês anterior sob o mês novo', (
    tester,
  ) async {
    await openTransactions(tester);
    expect(find.textContaining('3 lançamentos'), findsOneWidget);

    tester.view.physicalSize = const Size(320 * 3, 800 * 3);
    await settle(tester);
    await pickSegment(tester, 'Gastos');
    final strip = tester.getSize(find.byType(ResultStrip));

    await tester.tap(find.byTooltip('Mês anterior'));
    await tester.pump();

    expect(find.textContaining('3 lançamentos').hitTestable(), findsNothing);
    expect(tester.getSize(find.byType(ResultStrip)), strip);
    expect(segment('2'), findsNothing);
    await settle(tester);
    expect(find.textContaining('0 lançamentos'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T03 os controles têm alvo de 48 dp', (tester) async {
    await openTransactions(tester);
    expect(tester.getSize(kindPill).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(kindPill).width, greaterThanOrEqualTo(48));
    await tapAndSettle(tester, kindPill);

    for (final target in [segment('Gastos'), categoryTile('Todas')]) {
      final ink = find.ancestor(of: target, matching: find.byType(InkWell));
      expect(tester.getSize(ink.first).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(ink.first).width, greaterThanOrEqualTo(48));
    }
    expect(tester.getSize(advanced), const Size.square(48));
    await unmountApp(tester);
  });

  void expectWhole(WidgetTester tester, Finder finder, String word) {
    final paragraph = tester.renderObject<RenderParagraph>(finder);
    expect(paragraph.didExceedMaxLines, isFalse, reason: word);
    final start = paragraph.text.toPlainText().indexOf(word);
    expect(
      paragraph.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + word.length),
      ),
      hasLength(1),
      reason: word,
    );
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('T03 em 320 dp a ${scale}x os filtros se leem e a lista fica '
        'na tela, também com teclado', (tester) async {
      await openTransactions(tester);
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);

      expect(tester.takeException(), isNull);
      expectWhole(tester, segment('Tudo'), 'Tudo');
      expect(segment('1'), findsOneWidget);
      expect(find.text('Todas as contas'), findsNothing);
      final summary = inside(ResultStrip, r'3 lançamentos · gastos R$ 185,00');
      expectWhole(tester, summary, '185,00');
      await tapAndSettle(tester, kindPill);
      expect(tester.takeException(), isNull);
      for (final label in ['Tudo', 'Gastos', 'Entradas', 'Conferir']) {
        expectWhole(tester, segment(label), label);
        expect(tester.getRect(segment(label)).right, lessThanOrEqualTo(320));
      }
      expectWhole(
        tester,
        categoryTile('Restaurantes e Delivery'),
        'Restaurantes',
      );
      expectWhole(tester, categoryTile('Sem categoria'), 'categoria');
      final strip = inside(ResultStrip, r'3 lançamentos · gastos R$ 185,00');
      expectWhole(tester, strip, '185,00');

      final list = find.descendant(
        of: find.byType(TransactionsScreen),
        matching: find.byType(ListView),
      );
      double visibleListHeight() =>
          tester.getSize(list).height -
          MediaQuery.paddingOf(tester.element(list)).bottom;
      expect(visibleListHeight(), greaterThanOrEqualTo(100));
      final filters = tester.widget<Scrollbar>(
        find.descendant(
          of: find.byType(TransactionsScreen),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollbar && w.thumbVisibility == true,
          ),
        ),
      );
      expect(
        filters.controller!.position.maxScrollExtent,
        scale == 1 ? 0 : greaterThan(0),
        reason: 'a 1x os filtros cabem inteiros; a 2x rolam',
      );
      await tester.ensureVisible(strip);
      await settle(tester);
      expect(strip.hitTestable(), findsOneWidget);

      await tapAndSettle(tester, find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(visibleListHeight(), greaterThan(40));
      await unmountApp(tester);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('T03 em 320 dp a ${scale}x as contas se leem na folha', (
      tester,
    ) async {
      await openTransactions(tester);
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      await tapAndSettle(tester, advanced);

      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(inSheet('Contas')).dy,
        lessThan(tester.getTopLeft(inSheet('Origem')).dy),
      );
      for (final (label, word) in [
        ('Todas as contas', 'contas'),
        ('Nubank Cartão', 'Cartão'),
      ]) {
        expectWhole(tester, inSheet(label), word);
        final tile = find.ancestor(
          of: inSheet(label),
          matching: find.byType(ListTile),
        );
        expect(tester.getSize(tile).height, greaterThanOrEqualTo(48));
      }
      await unmountApp(tester);
    });
  }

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
    expect(find.text('Nenhum lançamento neste mês.'), findsNothing);
    await settle(tester);
    expect(find.text('SEGUNDA, 12 DE OUTUBRO'), findsNothing);
    expect(find.text('Nenhum lançamento neste mês.'), findsOneWidget);

    await tester.tap(find.byTooltip('Próximo mês'));
    await tester.pump();
    expect(find.text('Nenhum lançamento neste mês.'), findsNothing);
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
      expect(container.read(selectionProvider), isEmpty, reason: change.key);
      await settle(tester);
    }

    filter.setCategories({cat[SystemCategory.leisure]});
    await settle(tester);
    container.read(selectionProvider.notifier).toggle('i1');
    filter.setCategories({cat[SystemCategory.leisure]});
    filter.setSegment(KindSegment.all);
    await settle(tester);
    expect(container.read(selectionProvider), {'i1'}, reason: 'nada mudou');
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

  testWidgets('R11.9 o importado sem par sai de Conferir e aparece no filtro '
      '"Não lançado", sem o Uber', (tester) async {
    await insert('i2', 'Show', -3000, origin: TransactionOrigin.imported);
    await insert(
      'i3',
      'Uber',
      -2000,
      origin: TransactionOrigin.imported,
      category: SystemCategory.transport,
    );
    await openTransactions(tester);

    await pickSegment(tester, 'Conferir');

    expect(segment('1'), findsOneWidget);
    expect(find.text('Livro'), findsOneWidget);
    for (final name in ['Show', 'Pizza', 'Uber', 'Cinemark']) {
      expect(find.text(name), findsNothing, reason: name);
    }

    await tapAndSettle(tester, advanced);
    await tapAndSettle(tester, inSheet('Não lançado'));
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await settle(tester);

    expect(find.text('Show'), findsOneWidget);
    for (final name in ['Livro', 'Pizza', 'Uber', 'Cinemark']) {
      expect(find.text(name), findsNothing, reason: name);
    }
    await unmountApp(tester);
  });

  testWidgets('R11.8 "Manter" zera o contador e esvazia Conferir', (
    tester,
  ) async {
    await (db.delete(db.transactions)..where((t) => t.id.equals('m2'))).go();
    await openTransactions(tester);
    expect(segment('1'), findsOneWidget);

    await tapAndSettle(tester, find.text('Livro'));
    await tapAndSettle(tester, find.text('Manter'));
    await tapAndSettle(tester, find.byType(BackButton));

    expect(segment('1'), findsNothing);
    await pickSegment(tester, 'Conferir');
    expect(find.text('Livro'), findsNothing);
    expect(find.text('Nada com esses filtros'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T03 as categorias seguem o tipo, e trocar tira a que não cabe', (
    tester,
  ) async {
    await openTransactions(tester);
    final container = containerOf(tester);
    Set<String?> chosen() =>
        container.read(transactionFilterProvider).categoryIds;
    expect(categoryTile('Lazer'), findsOneWidget);
    expect(categoryTile('Freelance'), findsOneWidget);

    await tapAndSettle(tester, categoryTile('Lazer'));
    await tapAndSettle(tester, categoryTile('Sem categoria'));
    await pickSegment(tester, 'Gastos');
    expect(categoryTile('Freelance'), findsNothing);
    expect(chosen(), {cat[SystemCategory.leisure], null});

    await pickSegment(tester, 'Entradas');
    expect(categoryTile('Freelance'), findsOneWidget);
    expect(categoryTile('Lazer'), findsNothing);
    expect(categoryTile('Sem categoria'), findsOneWidget);
    expect(chosen(), {null});

    await pickSegment(tester, 'Conferir');
    expect(categoryTile('Lazer'), findsOneWidget);
    expect(categoryTile('Freelance'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T03 trocar o tipo mantém à vista a categoria escolhida', (
    tester,
  ) async {
    await openTransactions(tester);
    await tapAndSettle(tester, categoryTile('Salário'));
    await pickSegment(tester, 'Entradas');

    final tile = tester.getRect(categoryTile('Salário'));
    expect(tile.left, greaterThanOrEqualTo(0));
    expect(tile.right, lessThanOrEqualTo(412));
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
    expectSelected(tester, categoryTile('Restaurantes e Delivery'), true);
    expectSelected(tester, categoryTile('Sem categoria'), true);
    await unmountApp(tester);
  });
}
