import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/budgets/presentation/budget_tiles.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/merchant_rules/data/merchant_rules_repository.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/people/presentation/people_screen.dart';
import 'package:vilanance/people/presentation/person_entry_tile.dart';
import 'package:vilanance/people/presentation/person_screen.dart';
import 'package:vilanance/shell/router.dart';

import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

const indicator = 34.0;
const keyboard = 250.0;
const shortScreenHeight = 500.0;
const screenWidth = 412.0;
const installmentLabel = 'Geladeira 1/3';
const ruleLabel = 'Exato “BAR DO JOAO” → Bar do João';

typedef ScreenSize = ({
  String name,
  double width,
  double height,
  double indicator,
  double keyboard,
});

const screenSizes = <ScreenSize>[
  (name: '375x667', width: 375, height: 667, indicator: 0, keyboard: 260),
  (name: '375x812', width: 375, height: 812, indicator: 34, keyboard: 336),
  (name: '360x640', width: 360, height: 640, indicator: 48, keyboard: 260),
];

const saveButtons = <String, String>{
  'T12 editor de teto': 'Salvar teto',
  'T08 conta': 'Salvar',
  'T10 regra': 'Salvar',
  'T09 categoria': 'Salvar',
};

typedef Opener = Future<void> Function(WidgetTester tester);

typedef SafeAreaCase = ({
  String name,
  Opener open,
  Finder Function() last,
  bool shortScreen,
});

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late FakeStatementFileSource files;
  late Map<SystemCategory, String> cat;
  late String card;

  Future<void> installment(int number) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: 'parcela-$number',
          accountId: card,
          origin: TransactionOrigin.manual,
          purchaseDate: DateTime.utc(2026, 10, 12),
          competence: YearMonth(2026, 10),
          cleanDescription: 'Geladeira $number/3',
          amountCents: -30000,
          type: TransactionType.purchase,
          categoryId: Value(cat[SystemCategory.leisure]),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.awaiting),
          installmentGroupId: const Value('geladeira'),
          installmentNumber: Value(number),
          installmentTotal: const Value(3),
          createdAt: testToday,
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    files = FakeStatementFileSource()
      ..nextPick = cardCsv([
        '2026-10-04,Cinemark Iguatemi,37.50',
        for (var i = 0; i < 15; i++) '2026-10-05,,1.00',
      ]);
    cat = await CategoriesRepository(db).systemIds();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    await BudgetsRepository(db).insert(
      Budget(
        id: 'lazer',
        categoryId: cat[SystemCategory.leisure]!,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
    await MerchantRulesRepository(db).insert(
      RuleProposal(
        pattern: 'BAR DO JOAO',
        matchType: RuleMatchType.exact,
        cleanName: 'Bar do João',
        origin: RuleOrigin.learned,
      ),
      now: DateTime.utc(2026, 10, 2),
    );
    await db
        .into(db.installmentGroups)
        .insert(
          InstallmentGroupsCompanion.insert(
            id: 'geladeira',
            accountId: card,
            cleanDescription: 'Geladeira',
            totalInstallments: 3,
            installmentAmountCents: 30000,
            purchaseDate: DateTime.utc(2026, 10, 12),
          ),
        );
    for (final number in [1, 2, 3]) {
      await installment(number);
    }
  });

  Future<void> start(WidgetTester tester, {bool shortScreen = false}) async {
    await pumpApp(tester, db, files: files, bottomInset: indicator);
    if (shortScreen) {
      tester.view.physicalSize = const Size(
        screenWidth * 3,
        shortScreenHeight * 3,
      );
      await settle(tester);
    }
  }

  double screenHeight(WidgetTester tester) =>
      tester.view.physicalSize.height / tester.view.devicePixelRatio;

  Future<void> resize(
    WidgetTester tester,
    ScreenSize size, {
    required bool keyboardOpen,
  }) async {
    final indicatorPx = FakeViewPadding(bottom: size.indicator * 3);
    tester.view.physicalSize = Size(size.width * 3, size.height * 3);
    tester.view.viewPadding = indicatorPx;
    tester.view.padding = keyboardOpen ? FakeViewPadding.zero : indicatorPx;
    tester.view.viewInsets = FakeViewPadding(
      bottom: keyboardOpen ? size.keyboard * 3 : 0,
    );
    await settle(tester);
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await settle(tester);
  }

  Future<void> scrollToEnd(WidgetTester tester, Finder scrollable) async {
    final position = tester
        .state<ScrollableState>(
          find
              .descendant(of: scrollable, matching: find.byType(Scrollable))
              .first,
        )
        .position;
    while (position.pixels < position.maxScrollExtent) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
    }
    await settle(tester);
  }

  Future<void> openSettingsPage(WidgetTester tester, String entry) async {
    await tapAndSettle(tester, find.text('Ajustes').last);
    await tapAndSettle(tester, find.text(entry));
  }

  Future<void> openRoute(WidgetTester tester, String route) async {
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(route),
    );
    await settle(tester);
  }

  Future<void> openDetail(WidgetTester tester) => tapAndSettle(
    tester,
    find.text('Extrato').last,
  ).then((_) => tapAndSettle(tester, find.text(installmentLabel)));

  Future<void> openBudgets(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Gerenciar'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    await tapAndSettle(tester, find.text('Gerenciar'));
  }

  Future<void> openReadingDetails(WidgetTester tester) async {
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
    await tapAndSettle(tester, find.text('Escolher arquivo'));
    final button = find.text('Ver o lançamento');
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(button, 200, scrollable: list);
    await tapAndSettle(tester, button);
    await tester.scrollUntilVisible(
      find.text('Ver linhas'),
      200,
      scrollable: list,
    );
    await settle(tester);
  }

  Future<String> sharedPurchases() async {
    final people = PeopleRepository(db);
    final ana = await people.create(name: 'Ana', now: DateTime.utc(2026));
    for (var i = 0; i < 12; i++) {
      await people.create(name: 'Pessoa $i', now: DateTime.utc(2026, 2, i + 1));
    }
    for (final number in [1, 2, 3]) {
      await people.replaceShares('parcela-$number', [PersonShare(ana, -30000)]);
    }
    return ana;
  }

  Finder inSheet(Type type) => find.descendant(
    of: find.byType(BottomSheet),
    matching: find.byType(type),
  );

  final sheets = <SafeAreaCase>[
    (
      name: 'T12 editor de teto',
      open: (tester) async {
        await openBudgets(tester);
        await tapAndSettle(tester, find.text('Lazer').last);
      },
      last: () => find.widgetWithText(TextButton, 'Sem teto'),
      shortScreen: false,
    ),
    (
      name: 'T08 conta',
      open: (tester) async {
        await openSettingsPage(tester, 'Contas');
        await tapAndSettle(tester, find.byTooltip('Nova conta'));
      },
      last: () => find.widgetWithText(FilledButton, 'Salvar'),
      shortScreen: false,
    ),
    (
      name: 'T10 regra',
      open: (tester) async {
        await openSettingsPage(tester, 'Regras de estabelecimentos');
        await tapAndSettle(tester, find.text(ruleLabel));
      },
      last: () => find.widgetWithText(TextButton, 'Excluir regra'),
      shortScreen: false,
    ),
    (
      name: 'T09 categoria',
      open: (tester) async {
        await openSettingsPage(tester, 'Categorias');
        await tapAndSettle(tester, find.byTooltip('Nova categoria'));
      },
      last: () => find.widgetWithText(FilledButton, 'Salvar'),
      shortScreen: false,
    ),
    (
      name: 'T06 lançar',
      open: (tester) =>
          tapAndSettle(tester, find.byKey(const Key('bottom-bar-launch'))),
      last: () => find.byKey(const Key('lancar-save-and-new')),
      shortScreen: false,
    ),
  ];

  final SafeAreaCase detailsSheet = (
    name: 'T06 detalhes',
    open: (tester) async {
      await tapAndSettle(tester, find.byKey(const Key('bottom-bar-launch')));
      await tapAndSettle(tester, find.byKey(const Key('context-pill-details')));
    },
    last: () => find.widgetWithText(FilledButton, 'Pronto'),
    shortScreen: false,
  );

  final others = <SafeAreaCase>[
    (
      name: 'escolha de opção',
      open: (tester) async {
        await openDetail(tester);
        await tapAndSettle(tester, find.text('Categoria'));
        await scrollToEnd(tester, inSheet(ListView));
      },
      last: () => inSheet(ListTile).last,
      shortScreen: false,
    ),
    (
      name: 'R4.5 linhas ignoradas',
      open: (tester) async {
        await openReadingDetails(tester);
        await tapAndSettle(tester, find.text('Ver linhas'));
        await scrollToEnd(tester, inSheet(ListView));
      },
      last: () => inSheet(ListTile).last,
      shortScreen: false,
    ),
    (
      name: 'T04 parcelas',
      open: (tester) async {
        await openDetail(tester);
        await tapAndSettle(tester, find.text('Ver as outras 2'));
      },
      last: () => inSheet(ListTile).last,
      shortScreen: false,
    ),
    (
      name: 'T04 detalhe',
      open: (tester) async {
        await openDetail(tester);
        await scrollToEnd(tester, find.byType(ListView).last);
      },
      last: () => find.text('Lançado por você em 19/10'),
      shortScreen: true,
    ),
    (
      name: 'T15 pessoas',
      open: (tester) async {
        await sharedPurchases();
        await openRoute(tester, Routes.people);
        await scrollToEnd(tester, find.byType(PeopleScreen));
      },
      last: () => find
          .descendant(
            of: find.byType(PeopleScreen),
            matching: find.byType(ListTile),
          )
          .last,
      shortScreen: true,
    ),
    (
      name: 'T15 pessoa',
      open: (tester) async {
        final ana = await sharedPurchases();
        await openRoute(tester, Routes.person(ana));
        await scrollToEnd(tester, find.byType(PersonScreen));
      },
      last: () => find.byType(PersonEntryTile).last,
      shortScreen: true,
    ),
    (
      name: 'T12 tetos e acompanhamento',
      open: (tester) async {
        await openBudgets(tester);
        await scrollToEnd(tester, find.byType(ListView).last);
      },
      last: () => find.byType(UntrackedBudgetTile).last,
      shortScreen: true,
    ),
  ];

  for (final c in [...sheets, detailsSheet, ...others]) {
    testWidgets(
      '${c.name}: o último item termina acima do indicador de início',
      (tester) async {
        await start(tester, shortScreen: c.shortScreen);
        await c.open(tester);

        expect(
          tester.getRect(c.last()).bottom,
          lessThanOrEqualTo(screenHeight(tester) - indicator),
        );
        await unmountApp(tester);
      },
    );
  }

  final keyboardSheets = [
    ...sheets.where((c) => saveButtons.containsKey(c.name)),
    detailsSheet,
  ];

  for (final c in keyboardSheets) {
    testWidgets(
      '${c.name}: com o teclado aberto o recuo não é somado duas vezes',
      (tester) async {
        await start(tester);
        await c.open(tester);

        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
        tester.view.padding = FakeViewPadding.zero;
        await settle(tester);
        final withIndicator = tester.getRect(c.last()).bottom;
        tester.view.viewPadding = FakeViewPadding.zero;
        await settle(tester);
        final withoutIndicator = tester.getRect(c.last()).bottom;

        expect(withIndicator, withoutIndicator);
        expect(
          withIndicator,
          lessThanOrEqualTo(screenHeight(tester) - keyboard),
        );
        await unmountApp(tester);
      },
    );
  }

  final scrollableSheets = sheets.where((c) => saveButtons.containsKey(c.name));

  for (final c in scrollableSheets) {
    for (final size in screenSizes) {
      testWidgets(
        '${c.name} em ${size.name}: com o teclado aberto não estoura e o '
        'Salvar fica alcançável rolando',
        (tester) async {
          await start(tester);
          await c.open(tester);

          await resize(tester, size, keyboardOpen: true);

          expect(tester.takeException(), isNull);
          await scrollToEnd(tester, inSheet(SingleChildScrollView));
          final save = find.widgetWithText(FilledButton, saveButtons[c.name]!);
          expect(
            tester.getRect(save).bottom,
            lessThanOrEqualTo(screenHeight(tester) - size.keyboard),
          );
          expect(save.hitTestable(), findsOneWidget);
          await unmountApp(tester);
        },
      );

      testWidgets(
        '${c.name} em ${size.name}: com o teclado fechado a folha tem o '
        'tamanho do conteúdo',
        (tester) async {
          await start(tester);
          await c.open(tester);

          await resize(tester, size, keyboardOpen: false);

          expect(tester.takeException(), isNull);
          for (final scrollable in tester.stateList<ScrollableState>(
            inSheet(Scrollable),
          )) {
            expect(scrollable.position.maxScrollExtent, 0);
          }
          expect(
            screenHeight(tester) - tester.getRect(c.last()).bottom,
            closeTo(24 + size.indicator, 0.01),
          );
          await unmountApp(tester);
        },
      );
    }
  }

  testWidgets('T04 arrastar da borda esquerda volta para a lista', (
    tester,
  ) async {
    await pumpApp(tester, db);
    await openDetail(tester);
    expect(find.byTooltip('Excluir'), findsOneWidget);

    await tester.dragFrom(const Offset(2, 400), const Offset(300, 0));
    await settle(tester);

    expect(find.byTooltip('Excluir'), findsNothing);
    expect(find.text(installmentLabel), findsOneWidget);
    await unmountApp(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
    'R4.8 arrastar da borda esquerda sai do recebimento e mantém o lote em staging',
    (tester) async {
      await pumpApp(tester, db, files: files);
      unawaited(
        ProviderScope.containerOf(
          tester.element(find.byType(VilananceApp)),
        ).read(routerProvider).push(Routes.receipt),
      );
      await settle(tester);
      await tapAndSettle(tester, find.text('Escolher arquivo'));
      expect(find.text('Confirmar e fechar período'), findsOneWidget);

      await tester.dragFrom(const Offset(2, 400), const Offset(300, 0));
      await settle(tester);

      expect(find.text('Confirmar e fechar período'), findsNothing);
      expect(find.text('Continuar recebimento'), findsOneWidget);
      final batch = await db.select(db.importBatches).getSingle();
      expect(batch.status, BatchStatus.staging);
      await unmountApp(tester);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
