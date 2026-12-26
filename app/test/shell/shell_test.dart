import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/accounts/presentation/accounts_screen.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/home/presentation/home_screen.dart';
import 'package:vilanance/home/presentation/spend_by_account.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/presentation/people_screen.dart';
import 'package:vilanance/settings/presentation/settings_screen.dart';
import 'package:vilanance/shell/bottom_bar.dart';
import 'package:vilanance/shell/bottom_bar_items.dart';
import 'package:vilanance/shell/router.dart';
import 'package:vilanance/transactions/presentation/detail/detail_screen.dart';
import 'package:vilanance/transactions/presentation/list/transaction_tile.dart';
import 'package:vilanance/transactions/presentation/list/transactions_screen.dart';
import 'package:vilanance/transactions/presentation/undo_snack_bar.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

const indicator = 34.0;
const minVisibleList = 100.0;
const screenHeight = 640.0;
const tabs = ['Início', 'Extrato', 'Ajustes'];
final launch = find.byKey(const Key('bottom-bar-launch'));

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;

  setUp(() => db = openTestDatabase());

  Future<void> seed() async {
    final categories = await CategoriesRepository(db).systemIds();
    final accounts = [
      for (var i = 1; i <= 4; i++)
        await AccountsRepository(db).create(
          name: 'Nubank Cartão $i',
          institution: Institution.nubank,
          kind: AccountKind.creditCard,
          now: DateTime.utc(2026, 1, i),
        ),
    ];
    for (var i = 0; i < 16; i++) {
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'gasto-$i',
              accountId: accounts[i % accounts.length],
              origin: TransactionOrigin.manual,
              purchaseDate: DateTime.utc(2026, 10, i + 1),
              competence: YearMonth(2026, 10),
              cleanDescription: 'Cinema $i',
              amountCents: -1000 - i,
              type: TransactionType.purchase,
              categoryId: Value(categories[SystemCategory.leisure]),
              recordStatus: RecordStatus.confirmed,
              reconciliationStatus: const Value(ReconciliationStatus.awaiting),
              createdAt: testToday,
            ),
          );
    }
  }

  Future<void> start(
    WidgetTester tester, {
    double width = 360,
    double height = screenHeight,
    double scale = 1,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, db, bottomInset: indicator);
    tester.view.physicalSize = Size(width * 3, height * 3);
    await settle(tester);
  }

  Future<void> openTab(WidgetTester tester, String tab) async {
    await tester.tap(
      find.descendant(of: find.byType(VBottomBar), matching: find.text(tab)),
    );
    await settle(tester);
  }

  GoRouter router(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(VilananceApp)),
  ).read(routerProvider);

  Future<void> scrollToEnd(WidgetTester tester, Type screen) async {
    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.descendant(
                  of: find.byType(screen),
                  matching: find.byType(ListView),
                ),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    while (position.pixels < position.maxScrollExtent) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
    }
    await settle(tester);
  }

  Finder snackSurface() => find
      .descendant(of: find.byType(SnackBar), matching: find.byType(Material))
      .first;

  testWidgets('a barra tem só as 3 abas e o "+" à parte', (tester) async {
    await start(tester);

    for (final label in [...tabs, 'Lançar gasto ou entrada']) {
      expect(
        find.descendant(
          of: find.byType(VBottomBar),
          matching: find.bySemanticsLabel(label),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    for (final gone in ['Receber', 'Transações', 'Lançar']) {
      expect(
        find.descendant(of: find.byType(VBottomBar), matching: find.text(gone)),
        findsNothing,
        reason: gone,
      );
    }
    expect(find.byType(BarTabItem), findsNWidgets(3));
    expect(tester.getSize(launch), const Size.square(64));
    await unmountApp(tester);
  });

  testWidgets('a aba Extrato leva à T03 com o título "Extrato"', (
    tester,
  ) async {
    await start(tester);
    await openTab(tester, 'Extrato');
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Extrato')),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('R9.1 o "+" abre o T06 das três abas', (tester) async {
    await start(tester);

    for (final tab in tabs) {
      await openTab(tester, tab);
      await tester.tap(launch);
      await settle(tester);
      expect(find.byType(BottomSheet), findsOneWidget, reason: tab);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
    }

    await unmountApp(tester);
  });

  final lastItems = <String, (Type, Finder Function())>{
    'Início': (HomeScreen, () => find.byType(SpendByAccount)),
    'Extrato': (TransactionsScreen, () => find.byType(TransactionTile).last),
    'Ajustes': (SettingsScreen, () => find.text('Sobre o Vilanance')),
  };

  for (final MapEntry(key: tab, value: (screen, last)) in lastItems.entries) {
    testWidgets('$tab: o último item rola até ficar acima da barra e do "+"', (
      tester,
    ) async {
      await seed();
      await start(tester);
      await openTab(tester, tab);
      await scrollToEnd(tester, screen);

      expect(
        tester.getRect(last()).bottom,
        lessThanOrEqualTo(tester.getRect(launch).top),
      );
      await unmountApp(tester);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'a barra cabe em 320 dp a ${scale}x, acima do indicador do sistema',
      (tester) async {
        await seed();
        await start(tester, width: 320, scale: scale);

        for (final tab in tabs) {
          await openTab(tester, tab);
          expect(tester.takeException(), isNull, reason: tab);
          for (final label in tabs) {
            final text = find.descendant(
              of: find.byType(VBottomBar),
              matching: find.text(label),
            );
            final paragraph = tester.renderObject<RenderParagraph>(text);
            expect(paragraph.didExceedMaxLines, isFalse, reason: label);
            expect(
              paragraph.getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: label.length),
              ),
              hasLength(1),
              reason: label,
            );
            expect(
              paragraph.getMaxIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(paragraph.size.width + 0.5),
              reason: label,
            );
            final pill = tester.getRect(
              find.ancestor(of: text, matching: find.byType(InkWell)).first,
            );
            final box = tester.getRect(text);
            expect(box.top, greaterThanOrEqualTo(pill.top), reason: label);
            expect(box.bottom, lessThanOrEqualTo(pill.bottom), reason: label);
            expect(
              pill.bottom,
              lessThanOrEqualTo(screenHeight - indicator),
              reason: label,
            );
          }
        }

        await unmountApp(tester);
      },
    );
  }

  testWidgets('em 320 x 480 dp a 200% a lista do Extrato não some atrás da '
      'barra', (tester) async {
    await seed();
    await start(tester, width: 320, height: 480, scale: 2);
    await openTab(tester, 'Extrato');
    final list = find.descendant(
      of: find.byType(TransactionsScreen),
      matching: find.byType(ListView),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(launch).top - tester.getRect(list).top,
      greaterThanOrEqualTo(minVisibleList),
    );
    await unmountApp(tester);
  });

  testWidgets(
    'o aviso com "Desfazer" do detalhe fica acima da barra e do "+"',
    (tester) async {
      await seed();
      await start(tester);
      await openTab(tester, 'Extrato');
      await tester.tap(find.byType(TransactionTile).first);
      await settle(tester);
      await tester.tap(find.byTooltip('Excluir'));
      await settle(tester);

      expect(find.byType(TransactionsScreen), findsOneWidget);
      expect(find.text('Desfazer'), findsOneWidget);
      expect(
        tester.getRect(snackSurface()).bottom,
        lessThanOrEqualTo(tester.getRect(launch).top),
      );
      await unmountApp(tester);
    },
  );

  testWidgets('em tela empilhada o aviso fica acima do indicador', (
    tester,
  ) async {
    await start(tester);
    unawaited(router(tester).push(Routes.accounts));
    await settle(tester);
    showUndoSnackBar(
      ScaffoldMessenger.of(tester.element(find.byType(AccountsScreen))),
      message: 'Lançamento excluído',
      actionLabel: 'Desfazer',
      action: () async {},
    );
    await settle(tester);

    final surface = tester.getRect(snackSurface());
    expect(surface.bottom, lessThanOrEqualTo(screenHeight - indicator));
    expect(surface.bottom, greaterThan(screenHeight - indicator - 24));
    await unmountApp(tester);
  });

  testWidgets('T15 Pessoas abre dos Ajustes por cima da barra, e id '
      'desconhecido não quebra', (tester) async {
    await start(tester);
    await openTab(tester, 'Ajustes');
    await tester.ensureVisible(find.text('Pessoas'));
    await settle(tester);
    await tester.tap(find.text('Pessoas'));
    await settle(tester);

    expect(find.byType(PeopleScreen), findsOneWidget);
    expect(find.byType(VBottomBar), findsNothing);

    unawaited(router(tester).push(Routes.person('nada')));
    await settle(tester);
    expect(find.text('Pessoa não encontrada.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('na seleção múltipla do Extrato o "+" some', (tester) async {
    await seed();
    await start(tester);
    await openTab(tester, 'Extrato');
    await tester.longPress(find.byType(TransactionTile).first);
    await settle(tester);
    expect(launch, findsNothing);

    await openTab(tester, 'Ajustes');
    expect(launch, findsOneWidget);

    await openTab(tester, 'Extrato');
    expect(launch, findsNothing);
    await tester.tap(find.byTooltip('Cancelar seleção'));
    await settle(tester);
    expect(launch, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('com o teclado aberto a barra e o "+" não sobem sobre a lista', (
    tester,
  ) async {
    await seed();
    await start(tester);
    await openTab(tester, 'Extrato');
    await tester.tap(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    tester.view.padding = FakeViewPadding.zero;
    await settle(tester);

    expect(find.byType(VBottomBar), findsNothing);
    expect(launch, findsNothing);
    final list = find.descendant(
      of: find.byType(TransactionsScreen),
      matching: find.byType(ListView),
    );
    expect(tester.getRect(list).bottom, screenHeight - 300);
    await unmountApp(tester);
  });

  testWidgets('ao lado do "+" o toque chega à lista; sob a barra, não', (
    tester,
  ) async {
    await seed();
    await start(tester);
    await openTab(tester, 'Extrato');

    await tester.tapAt(const Offset(180, screenHeight - 4));
    await tester.tapAt(Offset(8, tester.getCenter(find.byType(BarTabs)).dy));
    await settle(tester);
    expect(find.byType(DetailScreen), findsNothing);

    final beside = tester.getRect(launch);
    final row = find
        .byType(TransactionTile)
        .evaluate()
        .map((e) => tester.getRect(find.byWidget(e.widget)))
        .map((r) => r.intersect(beside.translate(-beside.left, 0)))
        .firstWhere((r) => r.height > 8);
    await tester.tapAt(row.center);
    await settle(tester);
    expect(find.byType(DetailScreen), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('numa janela mais baixa que a barra o Extrato não quebra', (
    tester,
  ) async {
    await seed();
    await start(tester, height: 200);
    await openTab(tester, 'Extrato');
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });

  testWidgets('nenhuma rota leva a /receber', (tester) async {
    await start(tester);
    expect(
      router(tester).configuration.findMatch(Uri.parse('/receber')).isError,
      isTrue,
    );
    await unmountApp(tester);
  });

  testWidgets('sair do Recebimento sem tela anterior volta ao Início', (
    tester,
  ) async {
    await start(tester);
    router(tester).go(Routes.receipt);
    await settle(tester);
    await tester.tap(find.byTooltip('Sair'));
    await settle(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });
}
