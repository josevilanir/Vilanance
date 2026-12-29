import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/home/presentation/home_screen.dart';
import 'package:vilanance/home/presentation/tracked_row.dart';
import 'package:vilanance/import_batches/application/import_batch_providers.dart';
import 'package:vilanance/import_batches/presentation/receipt_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/notification_suggestions/application/review_queue.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/budget_bar.dart';
import 'package:vilanance/theme/category_badge.dart';
import 'package:vilanance/theme/tokens.dart';
import 'package:vilanance/theme/v_card.dart';
import 'package:vilanance/transactions/presentation/lancar/lancar_sheet.dart';

import '../notification_suggestions/suggestion_fixtures.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late Map<SystemCategory, String> cat;

  setUp(() => db = openTestDatabase());

  final september = DateTime.utc(2026, 9, 10);
  const huge = 123456789012;

  Future<String> account(String name, int order) =>
      AccountsRepository(db).create(
        name: name,
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        closingDay: 25,
        dueDay: 2,
        now: DateTime.utc(2026, 1, order),
      );

  Future<void> batch(
    String accountId, {
    BatchStatus status = BatchStatus.confirmed,
    DateTime? periodEnd,
  }) => db
      .into(db.importBatches)
      .insert(
        ImportBatchesCompanion.insert(
          id: 'lote-$accountId-${status.name}',
          accountId: Value(accountId),
          fileName: 'fatura.csv',
          fileHash: 'h-$accountId-${status.name}',
          format: 'nubankCardCsv',
          status: status,
          periodStart: Value(DateTime.utc(2026, 10)),
          periodEnd: Value(periodEnd ?? DateTime.utc(2026, 10, 31)),
          createdAt: testToday,
        ),
      );

  Future<void> budget(String categoryId, int cents) =>
      BudgetsRepository(db).insert(
        Budget(
          id: 'teto-$categoryId',
          categoryId: categoryId,
          kind: BudgetKind.fixedAmount,
          amountCents: cents,
          validFrom: YearMonth(2026, 1),
        ),
      );

  Future<void> spend(
    String id,
    String accountId,
    String categoryId,
    int cents,
    DateTime date,
  ) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: accountId,
          origin: TransactionOrigin.manual,
          purchaseDate: date,
          competence: YearMonth.of(date),
          cleanDescription: id,
          amountCents: -cents,
          type: TransactionType.purchase,
          categoryId: Value(categoryId),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.awaiting),
          createdAt: testToday,
        ),
      );

  Future<List<String>> seed({int accounts = 4, int covered = 2}) async {
    cat = await CategoriesRepository(db).systemIds();
    await budget(cat[SystemCategory.leisure]!, 45000);
    final ids = [
      for (var i = 1; i <= accounts; i++) await account('Banco $i', i),
    ];
    for (final id in ids.take(covered)) {
      await batch(id);
    }
    return ids;
  }

  Future<void> growView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 3, 3000 * 3);
    await settle(tester);
  }

  Future<void> pumpHome(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => testToday),
        ],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const HomeScreen(),
        ),
      ),
    );
    await settle(tester);
  }

  Finder cardOf(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(VCard));

  final missingButton = find.widgetWithIcon(
    IconButton,
    Icons.error_outline_rounded,
  );
  final missingText = find.textContaining('Falta a fatura');
  final resume = find.text('Continuar recebimento');
  final sheet = find.byType(BottomSheet);
  final receive = find.widgetWithText(FilledButton, 'Receber');

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> expectCoverageThenLeave(WidgetTester tester) async {
    final receipt = find.byType(ReceiptScreen);
    expect(receipt, findsOneWidget);
    expect(find.byType(BottomSheet, skipOffstage: false), findsNothing);
    await growView(tester);
    for (var i = 1; i <= 4; i++) {
      expect(
        find.descendant(of: receipt, matching: find.text('Banco $i')),
        findsOneWidget,
      );
    }
    expect(find.text('Recebido até 31/10'), findsNWidgets(2));
    expect(find.text('Nada recebido ainda'), findsNWidgets(2));
    await tapAndSettle(tester, find.byTooltip('Sair'));
    expect(receipt, findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  }

  testWidgets('R12.2 a exclamação diz quantos faltam, à esquerda do olho', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await seed();
    await pumpApp(tester, db);

    expect(find.byTooltip('Falta receber 2 extratos'), findsOneWidget);
    final target = find.bySemanticsLabel('Falta receber 2 extratos');
    expect(target, findsOneWidget);
    expect(
      tester.getSemantics(target),
      isSemantics(isButton: true, hasTapAction: true),
    );
    final size = tester.getSize(missingButton);
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(
      tester.getRect(missingButton).right,
      lessThanOrEqualTo(tester.getRect(find.byTooltip('Ocultar valores')).left),
    );
    expect(find.textContaining(RegExp(r'\d+/\d+')), findsNothing);
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('a exclamação fala no singular com um extrato só', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await seed(accounts: 1, covered: 0);
    await pumpApp(tester, db);

    expect(find.bySemanticsLabel('Falta receber 1 extrato'), findsOneWidget);
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('R12.3 a folha diz o que falta em cada conta e abre o T05', (
    tester,
  ) async {
    await seed();
    await pumpApp(tester, db);
    expect(missingText, findsNothing);

    await tapAndSettle(tester, missingButton);
    for (final name in ['Banco 3', 'Banco 4']) {
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Falta a fatura do $name de 01/10 a 31/10'),
        ),
        findsOneWidget,
      );
    }
    expect(missingText, findsNWidgets(2));
    expect(tester.getSize(receive).height, greaterThanOrEqualTo(48));

    await tapAndSettle(tester, receive);
    await expectCoverageThenLeave(tester);
    await unmountApp(tester);
  });

  testWidgets('dois toques seguidos abrem uma folha e um Recebimento', (
    tester,
  ) async {
    await seed();
    await pumpApp(tester, db);

    await tester.tap(missingButton);
    await tester.tap(missingButton);
    await settle(tester);
    expect(find.byType(BottomSheet, skipOffstage: false), findsOneWidget);

    await tester.tap(receive);
    await tester.tap(receive);
    await settle(tester);
    expect(find.byType(ReceiptScreen, skipOffstage: false), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Sair'));
    await tapAndSettle(tester, missingButton);
    expect(sheet, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('sem nada faltando não há exclamação', (tester) async {
    await seed(accounts: 2, covered: 2);
    await pumpApp(tester, db);
    await tapAndSettle(tester, find.byTooltip('Mês anterior'));

    expect(missingButton, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('sem conta importável não há exclamação nem card de ação', (
    tester,
  ) async {
    await seed(accounts: 0, covered: 0);
    await pumpApp(tester, db);

    expect(missingButton, findsNothing);
    expect(missingText, findsNothing);
    expect(resume, findsNothing);
    expect(
      tester.getTopLeft(cardOf('Acompanhados')).dy,
      tester.getBottomLeft(find.byType(AppBar)).dy + 12,
    );
    await unmountApp(tester);
  });

  testWidgets('a exclamação é neutra no mês corrente e âmbar no parcial', (
    tester,
  ) async {
    await seed();
    await pumpApp(tester, db);
    final colors = tester.element(find.byType(HomeScreen)).colors;
    Color? color() =>
        tester.widget<Icon>(find.byIcon(Icons.error_outline_rounded)).color;

    expect(color(), colors.textVariant);
    await tapAndSettle(tester, find.byTooltip('Mês anterior'));
    expect(color(), colors.warning);
    await unmountApp(tester);
  });

  testWidgets('R12.3 lote em staging fica no card e a exclamação continua', (
    tester,
  ) async {
    final ids = await seed();
    await batch(ids.last, status: BatchStatus.staging);
    await pumpApp(tester, db);

    expect(cardOf('Continuar recebimento'), findsOneWidget);
    expect(find.text('Banco 4, aguardando sua confirmação'), findsOneWidget);
    expect(missingText, findsNothing);
    expect(missingButton, findsOneWidget);

    await tapAndSettle(tester, resume);
    expect(find.byType(ReceiptScreen), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R14 o card vai do lote para a revisão e some', (tester) async {
    final ids = await seed();
    await batch(ids.last, status: BatchStatus.staging);
    await addSuggestion(db);
    await addSuggestion(db);
    await pumpApp(tester, db);
    expect(resume, findsOneWidget);
    expect(find.textContaining('para revisar'), findsNothing);

    await db.delete(db.importBatches).go();
    await settle(tester);
    expect(resume, findsNothing);
    expect(cardOf('2 para revisar'), findsOneWidget);

    await db.delete(db.notificationSuggestions).go();
    await settle(tester);
    expect(find.textContaining('para revisar'), findsNothing);
    expect(missingText, findsNothing);
    expect(missingButton, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R14 erro ao ler a fila não derruba o Início', (tester) async {
    await seed();
    await pumpApp(
      tester,
      db,
      overrides: [
        reviewQueueProvider.overrideWith(
          (ref) => Stream.error(StateError('sem banco')),
        ),
      ],
    );
    expect(find.text('Acompanhados'), findsOneWidget);
    expect(find.textContaining('para revisar'), findsNothing);
    expect(missingButton, findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });

  for (final (door, taps) in [
    ('card', [resume]),
    ('exclamação', [missingButton, receive]),
  ]) {
    testWidgets('R4.4 descartar pelo $door volta ao Início', (tester) async {
      final ids = await seed();
      await batch(ids.last, status: BatchStatus.staging);
      await pumpApp(tester, db);
      for (final target in taps) {
        await tapAndSettle(tester, target);
      }
      await tapAndSettle(tester, find.byTooltip('Mais opções'));
      await tapAndSettle(tester, find.text('Descartar recebimento'));
      await tapAndSettle(tester, find.text('Descartar'));
      expect(find.byType(ReceiptScreen, skipOffstage: false), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(resume, findsNothing);
      await unmountApp(tester);
    });
  }

  testWidgets('R14 a revisão não pisca enquanto o lote carrega', (
    tester,
  ) async {
    await seed();
    await addSuggestion(db);
    final staging = StreamController<ImportBatchRow?>();
    await pumpApp(
      tester,
      db,
      overrides: [stagingBatchProvider.overrideWith((ref) => staging.stream)],
    );

    expect(find.text('Acompanhados'), findsOneWidget);
    expect(find.textContaining('para revisar'), findsNothing);

    staging.add(null);
    await settle(tester);
    expect(find.text('1 para revisar'), findsOneWidget);
    await unmountApp(tester);
    unawaited(staging.close());
  });

  testWidgets('erro ao ler o lote não esconde a revisão', (tester) async {
    await seed();
    await addSuggestion(db);
    await pumpApp(
      tester,
      db,
      overrides: [
        stagingBatchProvider.overrideWith(
          (ref) => Stream.error(StateError('sem banco')),
        ),
      ],
    );

    expect(find.text('1 para revisar'), findsOneWidget);
    await unmountApp(tester);
  });

  for (final (name, spentOn, covered, goBack, status) in [
    ('em andamento', testToday, 1, false, 'em andamento'),
    ('parcial', september, 0, true, 'parcial'),
    ('completo, com lote pendente', september, 2, true, 'completo'),
  ]) {
    testWidgets('T02 $name: Acompanhados, hero, ação, categoria, conta', (
      tester,
    ) async {
      final ids = await seed(accounts: 2, covered: covered);
      if (status == 'completo') {
        await batch(ids.first, status: BatchStatus.staging);
      }
      await spend(
        'Cinema',
        ids.first,
        cat[SystemCategory.leisure]!,
        5000,
        spentOn,
      );
      await pumpApp(tester, db);
      if (goBack) {
        await tester.tap(find.byTooltip('Mês anterior'));
        await settle(tester);
      }
      await growView(tester);

      final month = goBack ? 'setembro' : 'outubro';
      final blocks = [
        cardOf('Acompanhados'),
        cardOf('Gastos em $month · $status'),
        if (status == 'completo') cardOf('Continuar recebimento'),
        cardOf('A receber'),
        cardOf('Por categoria'),
        cardOf('Por conta'),
      ];
      final tops = [for (final block in blocks) tester.getTopLeft(block).dy];
      expect(tops, orderedEquals([...tops]..sort()));

      final cards = [
        for (final element in find.byType(VCard).evaluate())
          tester.getRect(find.byElementPredicate((e) => e == element)),
      ];
      expect(cards, hasLength(blocks.length));
      expect(missingText, findsNothing);
      for (final (i, rect) in cards.indexed) {
        expect(rect.left, 20);
        expect(rect.right, 392);
        if (i > 0) expect(rect.top - cards[i - 1].bottom, 12);
      }
      await unmountApp(tester);
    });
  }

  testWidgets('T02 mês vazio: Acompanhados é o primeiro card', (tester) async {
    await seed();
    await pumpApp(tester, db);
    await growView(tester);

    expect(find.textContaining('Gastos em'), findsNothing);
    final tops = [
      for (final block in [
        cardOf('Acompanhados'),
        cardOf('A receber'),
        cardOf('Lance seu primeiro gasto'),
      ])
        tester.getTopLeft(block).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(find.byType(VCard), findsNWidgets(3));
    expect(missingText, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('linha de Acompanhados: badge, rótulo na linha do nome e "+"', (
    tester,
  ) async {
    final ids = await seed(accounts: 1, covered: 1);
    final leisure = cat[SystemCategory.leisure]!;
    await spend('Cinema', ids.first, leisure, 5000, testToday);
    await pumpApp(tester, db);
    tester.view.physicalSize = const Size(600 * 3, 3000 * 3);
    await settle(tester);

    final card = cardOf('Acompanhados');
    Finder inCard(Finder matching) =>
        find.descendant(of: card, matching: matching);
    final name = tester.getRect(inCard(find.text('Lazer')));
    final band = tester.getRect(inCard(find.text('Dentro · 11%')));
    final bar = tester.getRect(inCard(find.byType(BudgetBar)));
    final value = tester.getRect(
      inCard(find.text(r'R$ 50,00 de R$ 450,00')).last,
    );
    final badge = inCard(find.byType(CategoryBadge)).first;
    final plus = find.byTooltip('Lançar em Lazer');

    expect((name.center.dy - band.center.dy).abs(), lessThan(4));
    expect(band.left, greaterThan(name.left));
    expect(bar.top, greaterThan(name.bottom - 1));
    expect(value.top, greaterThan(bar.bottom - 1));
    expect(tester.getSize(badge), const Size.square(40));
    expect(tester.getRect(badge).right, lessThan(name.left));
    expect(tester.getSize(plus).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(plus).height, greaterThanOrEqualTo(44));
    expect(tester.getRect(plus).left, greaterThanOrEqualTo(bar.right));

    await tester.tap(plus);
    await settle(tester);
    expect(find.byType(LancarSheet), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('sem teto a linha mostra nome e valor, sem barra', (
    tester,
  ) async {
    cat = await CategoriesRepository(db).systemIds();
    await pumpApp(tester, db);
    await growView(tester);

    expect(find.text('Lazer'), findsOneWidget);
    expect(find.byType(BudgetBar), findsNothing);
    expect(
      find.descendant(
        of: find.widgetWithText(TrackedRow, 'Lazer'),
        matching: find.text(r'R$ 0,00'),
      ),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('Por categoria: badge 32, linha de 44 e toque abre o T13', (
    tester,
  ) async {
    final ids = await seed(accounts: 1, covered: 1);
    await spend(
      'Feira',
      ids.first,
      cat[SystemCategory.groceries]!,
      5000,
      testToday,
    );
    await pumpApp(tester, db);
    await growView(tester);

    final card = cardOf('Por categoria');
    final badge = find.descendant(
      of: card,
      matching: find.byType(CategoryBadge),
    );
    expect(tester.getSize(badge), const Size.square(32));
    final row = find.ancestor(of: badge, matching: find.byType(InkWell));
    expect(tester.getSize(row).height, greaterThanOrEqualTo(44));

    await tester.tap(row);
    await settle(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('category-entries')),
        matching: find.text('Feira'),
      ),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('em texto grande o valor da categoria desce do nome', (
    tester,
  ) async {
    final ids = await seed(accounts: 1, covered: 1);
    await spend(
      'Feira',
      ids.first,
      cat[SystemCategory.groceries]!,
      huge,
      testToday,
    );
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpHome(tester, const Size(320, 3000));

    Finder inCard(Finder matching) =>
        find.descendant(of: cardOf('Por categoria'), matching: matching);
    final name = inCard(find.textContaining('Mercado'));
    final value = inCard(find.text(r'R$ 1.234.567.890,12'));
    expect(tester.getSize(name).width, greaterThan(150));
    expect(
      tester.getRect(value).top,
      greaterThanOrEqualTo(tester.getRect(name).bottom),
    );
    await unmountApp(tester);
    await db.close();
  });

  for (final (width, scale) in [(320.0, 1.0), (360.0, 1.0), (320.0, 2.0)]) {
    testWidgets('nome da categoria continua legível em $width dp a $scale', (
      tester,
    ) async {
      final ids = await seed(accounts: 1, covered: 1);
      final leisure = cat[SystemCategory.leisure]!;
      await spend('Cinema', ids.first, leisure, 54000, testToday);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpHome(tester, Size(width, 3000));

      for (final card in ['Acompanhados', 'Por categoria']) {
        final name = find.descendant(
          of: cardOf(card),
          matching: find.text('Lazer'),
        );
        expect(tester.getSize(name).width, greaterThanOrEqualTo(70 * scale));
      }
      final band = tester.getRect(find.text('Estourado · 120%'));
      expect(band.height, greaterThanOrEqualTo(12 * scale));
      expect(
        find.descendant(
          of: cardOf('Por categoria'),
          matching: find.text('Acompanhada'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
      await db.close();
    });
  }

  testWidgets('primeiro gasto do mês mantém viva a barra de Acompanhados', (
    tester,
  ) async {
    final ids = await seed(accounts: 1, covered: 1);
    await pumpApp(tester, db);
    await growView(tester);
    final bar = find.descendant(
      of: find.widgetWithText(TrackedRow, 'Lazer'),
      matching: find.byType(BudgetBar),
    );
    final before = tester.state(bar);

    final leisure = cat[SystemCategory.leisure]!;
    await spend('Cinema', ids.first, leisure, 5000, testToday);
    await settle(tester);

    expect(find.textContaining('Gastos em'), findsOneWidget);
    expect(tester.state(bar), same(before));
    await unmountApp(tester);
  });

  for (final staging in [false, true]) {
    testWidgets(
      'tela inteira cabe em 320 dp a 200%${staging ? ' com lote' : ''}',
      (tester) async {
        final ids = await seed(accounts: 4, covered: 1);
        if (staging) await batch(ids.last, status: BatchStatus.staging);
        final long = await CategoriesRepository(db).create(
          name: 'Manutenção do apartamento e condomínio',
          nature: CategoryNature.expense,
          icon: 'home',
          colorHue: 200,
          now: DateTime.utc(2026),
        );
        await CategoriesRepository(db).setTracked(long, tracked: true);
        await budget(long, huge ~/ 2);
        await spend('Obra', ids.first, long, huge, testToday);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, const Size(320, 640));
        expect(tester.takeException(), isNull);

        final list = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        final seen = <String>{};
        while (true) {
          for (final label in ['Acompanhados', 'Por categoria', 'Por conta']) {
            if (find.text(label).evaluate().isNotEmpty) seen.add(label);
          }
          expect(tester.takeException(), isNull);
          if (list.position.pixels >= list.position.maxScrollExtent) break;
          list.position.jumpTo(
            (list.position.pixels + 200).clamp(
              0,
              list.position.maxScrollExtent,
            ),
          );
          await settle(tester);
        }
        expect(seen, {'Acompanhados', 'Por categoria', 'Por conta'});
        await unmountApp(tester);
        await db.close();
      },
    );
  }
}
