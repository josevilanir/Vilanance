import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/months/application/month_status_service.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';
import 'package:vilanance/transactions/presentation/lancar/lancar_sheet.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';
import '../support/type_amount.dart';

class _FailingSaveRepository extends TransactionsRepository {
  _FailingSaveRepository(super.db);

  @override
  Future<void> insertManual(
    List<TransactionsCompanion> rows, {
    InstallmentGroupsCompanion? group,
  }) => Future.error(StateError('disco cheio'));
}

class _FailingUndoRepository extends TransactionsRepository {
  _FailingUndoRepository(super.db);

  @override
  Future<void> deleteWithEmptyGroups(Set<String> ids) =>
      Future.error(StateError('sem banco'));
}

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  final save = find.byKey(const Key('lancar-save'));
  final saveAndNew = find.byKey(const Key('lancar-save-and-new'));
  final lazer = find.byKey(const Key('category-Lazer'));
  final detailsPill = find.byKey(const Key('context-pill-details'));
  final description = find.byKey(const Key('lancar-description'));
  final note = find.byKey(const Key('lancar-note'));

  Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await settle(tester);
  }

  Future<void> openSheet(WidgetTester tester) =>
      tapAndSettle(tester, find.byKey(const Key('bottom-bar-launch')));

  Future<List<TransactionRow>> rows(AppDatabase db) =>
      db.select(db.transactions).get();

  Future<void> addLeisureBudget(AppDatabase db) async {
    final leisure = (await CategoriesRepository(
      db,
    ).systemIds())[SystemCategory.leisure]!;
    await BudgetsRepository(db).insert(
      Budget(
        id: 'teto',
        categoryId: leisure,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
  }

  Future<AppDatabase> start(WidgetTester tester) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);
    await openSheet(tester);
    return db;
  }

  Future<void> resize(
    WidgetTester tester, {
    required double width,
    required double height,
    double indicator = 0,
  }) async {
    final inset = FakeViewPadding(bottom: indicator * 3);
    tester.view.physicalSize = Size(width * 3, height * 3);
    tester.view.padding = inset;
    tester.view.viewPadding = inset;
    await settle(tester);
  }

  ScrollPosition middlePosition(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const Key('lancar-middle')),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  testWidgets('T06 sem valor e sem categoria mostra os erros e não grava', (
    tester,
  ) async {
    final db = await start(tester);

    await tapAndSettle(tester, save);

    expect(find.text('Informe o valor'), findsOneWidget);
    expect(find.text('Escolha a categoria'), findsOneWidget);
    expect(await rows(db), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('T06 salvar grava na Carteira e o aviso desfaz', (tester) async {
    final db = await start(tester);

    await typeAmount(tester, '3700');
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, save);

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text(r'Lazer: R$ 37,00 salvo'), findsOneWidget);
    expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isFalse);
    final saved = (await rows(db)).single;
    expect(saved.amountCents, -3700);
    expect(saved.reconciliationStatus, ReconciliationStatus.none);

    await tapAndSettle(tester, find.text('Desfazer'));
    expect(await rows(db), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('T06 toque duplo em Salvar grava uma vez só', (tester) async {
    final db = await start(tester);
    await typeAmount(tester, '3700');
    await tapAndSettle(tester, lazer);

    await tester.tap(save);
    await tester.tap(save, warnIfMissed: false);
    await settle(tester);

    expect(await rows(db), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('T06 toque duplo em Salvar e outro grava uma vez só', (
    tester,
  ) async {
    final db = await start(tester);
    await typeAmount(tester, '3700');
    await tapAndSettle(tester, lazer);

    await tester.tap(saveAndNew);
    await tester.tap(saveAndNew, warnIfMissed: false);
    await settle(tester);

    expect(await rows(db), hasLength(1));
    expect(find.text('Informe o valor'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R10.9 a prévia do teto segue a digitação', (tester) async {
    final db = openTestDatabase();
    await addLeisureBudget(db);
    await pumpApp(tester, db);
    await openSheet(tester);
    await tapAndSettle(tester, lazer);

    await typeAmount(tester, '3700');
    await settle(tester);
    expect(
      find.text(r'Lazer: R$ 0,00 → R$ 37,00 de R$ 450,00 (8%)'),
      findsOneWidget,
    );

    await tapAndSettle(tester, find.byKey(const Key('amount-key-backspace')));
    expect(find.textContaining(r'→ R$ 3,70 de R$ 450,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R10.9 a prévia soma só o que pesa no teto do mês', (
    tester,
  ) async {
    final db = openTestDatabase();
    await addLeisureBudget(db);
    await pumpApp(tester, db);
    await openSheet(tester);
    await tapAndSettle(tester, lazer);
    await typeAmount(tester, '120001');
    await settle(tester);
    expect(find.text('Este gasto estoura o teto.'), findsOneWidget);

    await tapAndSettle(tester, detailsPill);
    await tapAndSettle(tester, find.text('À vista'));
    await tapAndSettle(tester, find.text(r'3x de R$ 400,00').last);
    await tapAndSettle(tester, find.text('Pronto'));
    expect(
      find.text(r'Lazer: R$ 0,00 → R$ 400,01 de R$ 450,00 (88%)'),
      findsOneWidget,
    );
    expect(find.text('Este gasto estoura o teto.'), findsNothing);

    await tapAndSettle(tester, detailsPill);
    await tapAndSettle(tester, find.byType(Switch));
    await tapAndSettle(tester, find.text('Pronto'));
    expect(find.text(r'Lazer: R$ 0,00 de R$ 450,00 (0%)'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T06 a folha não abre o teclado do sistema e não tem alça', (
    tester,
  ) async {
    await start(tester);

    await typeAmount(tester, '1250');
    await tapAndSettle(tester, lazer);

    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byType(TextField), findsNothing);
    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.showDragHandle, isFalse);
    expect(tester.getSize(find.byType(LancarSheet)).height, 915);
    await unmountApp(tester);
  });

  testWidgets('R7.6 Gasto | Entrada troca as categorias', (tester) async {
    final db = await start(tester);
    await tapAndSettle(tester, lazer);

    await tapAndSettle(tester, find.text('Entrada'));

    expect(lazer, findsNothing);
    expect(find.byKey(const Key('category-more')), findsNothing);
    await typeAmount(tester, '5000');
    await tapAndSettle(tester, save);
    expect(find.text('Escolha a categoria'), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const Key('category-Salário')));
    await tapAndSettle(tester, save);
    expect((await rows(db)).single.amountCents, 5000);
    await unmountApp(tester);
  });

  testWidgets(
    'R9.9 Salvar e outro confirma na folha e o Desfazer vale uma vez',
    (tester) async {
      final db = await start(tester);
      await typeAmount(tester, '1250');
      await tapAndSettle(tester, lazer);

      await tapAndSettle(tester, saveAndNew);

      final confirmation = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(r'Lazer: R$ 12,50 salvo'),
      );
      expect(confirmation, findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('lancar-amount')),
          matching: find.text(r'R$ 0,00'),
        ),
        findsOneWidget,
      );
      expect(await rows(db), hasLength(1));

      final undo = find.text('Desfazer');
      await tester.tap(undo);
      await tester.tap(undo, warnIfMissed: false);
      await settle(tester);

      expect(await rows(db), isEmpty);
      expect(confirmation, findsNothing);
      expect(undo, findsNothing);
      await unmountApp(tester);
    },
  );

  testWidgets('R9.9 a confirmação some na próxima tecla de valor', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '1250');
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, saveAndNew);

    await typeAmount(tester, '3');
    await settle(tester);

    expect(find.text(r'Lazer: R$ 12,50 salvo'), findsNothing);
    expect(find.text('Desfazer'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T06 falha ao desfazer avisa dentro da folha', (tester) async {
    final db = openTestDatabase();
    await pumpApp(
      tester,
      db,
      overrides: [
        transactionsRepositoryProvider.overrideWithValue(
          _FailingUndoRepository(db),
        ),
      ],
    );
    await openSheet(tester);
    await typeAmount(tester, '1250');
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, saveAndNew);

    await tapAndSettle(tester, find.text('Desfazer'));

    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Não consegui desfazer.'),
      ),
      findsOneWidget,
    );
    expect(await rows(db), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('R9.11 mês completo mostra o aviso e deixa salvar', (
    tester,
  ) async {
    final db = openTestDatabase();
    await pumpApp(
      tester,
      db,
      overrides: [
        monthCompletenessProvider(YearMonth(2026, 10)).overrideWith(
          (ref) => Stream.value(
            const MonthCompleteness(MonthStatus.complete, [], accountCount: 1),
          ),
        ),
      ],
    );
    await openSheet(tester);

    expect(find.textContaining('já está completo'), findsOneWidget);
    await typeAmount(tester, '100');
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, save);
    expect(await rows(db), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('R9.2 + detalhes guarda o preenchido e grava no banco', (
    tester,
  ) async {
    final db = await start(tester);
    await typeAmount(tester, '3000');
    await tapAndSettle(tester, lazer);

    await tapAndSettle(tester, detailsPill);
    await tester.enterText(description, 'Cinema');
    await tester.enterText(note, 'com a Ana');
    await tapAndSettle(tester, find.text('À vista'));
    await tapAndSettle(tester, find.text(r'3x de R$ 10,00').last);
    await tapAndSettle(tester, find.text('Pronto'));

    expect(find.bySemanticsLabel('Detalhes preenchidos'), findsOneWidget);
    await tapAndSettle(tester, detailsPill);
    expect(tester.widget<TextField>(description).controller!.text, 'Cinema');
    expect(tester.widget<TextField>(note).controller!.text, 'com a Ana');
    expect(find.text(r'3x de R$ 10,00'), findsOneWidget);
    await tapAndSettle(tester, find.text('Pronto'));
    await tapAndSettle(tester, save);

    final saved = await rows(db);
    expect(saved, hasLength(3));
    expect(saved.map((r) => r.cleanDescription).toSet(), {'Cinema'});
    expect(saved.map((r) => r.note).toSet(), {'com a Ana'});
    await unmountApp(tester);
  });

  testWidgets('T06 Salvar e outro limpa os detalhes', (tester) async {
    await start(tester);
    await typeAmount(tester, '3000');
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, detailsPill);
    await tester.enterText(description, 'Cinema');
    await tester.enterText(note, 'com a Ana');
    await tapAndSettle(tester, find.text('Pronto'));
    await tapAndSettle(tester, saveAndNew);

    expect(find.bySemanticsLabel('Adicionar detalhes'), findsOneWidget);
    await tapAndSettle(tester, detailsPill);

    expect(tester.widget<TextField>(description).controller!.text, isEmpty);
    expect(tester.widget<TextField>(note).controller!.text, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R9.7 em Entrada os detalhes não oferecem parcelas', (
    tester,
  ) async {
    await start(tester);
    await tapAndSettle(tester, find.text('Entrada'));

    await tapAndSettle(tester, detailsPill);

    expect(find.text('Parcelas'), findsNothing);
    expect(find.text('Transferência entre minhas contas'), findsOneWidget);
    expect(find.text('É uma entrada'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T06 + detalhes em 360 x 640 com o teclado aberto não estoura', (
    tester,
  ) async {
    await start(tester);
    await resize(tester, width: 360, height: 640);
    await tapAndSettle(tester, detailsPill);

    tester.view.viewInsets = const FakeViewPadding(bottom: 260 * 3);
    await settle(tester);

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Pronto'));
    await settle(tester);
    expect(
      tester.getRect(find.text('Pronto')).bottom,
      lessThanOrEqualTo(640 - 260),
    );
    await unmountApp(tester);
  });

  const restaurants = 'Restaurantes e Delivery';
  const cardName = 'Nubank Cartão';

  Future<void> addCardAndRestaurantsBudget(AppDatabase db) async {
    await AccountsRepository(db).create(
      name: cardName,
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    final id = (await CategoriesRepository(
      db,
    ).systemIds())[SystemCategory.restaurants]!;
    await BudgetsRepository(db).insert(
      Budget(
        id: 'teto-restaurantes',
        categoryId: id,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
  }

  Future<void> pickCard(WidgetTester tester) async {
    await tapAndSettle(tester, find.byKey(const Key('context-pill-account')));
    await tapAndSettle(tester, find.text(cardName).last);
  }

  Finder inSheet(String text) =>
      find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

  for (final indicator in [0.0, 48.0]) {
    for (final (useCard, owner) in [
      (false, null),
      (true, null),
      (false, 'Ana'),
      (true, 'Maria Eduarda'),
    ]) {
      final state =
          'indicador ${indicator.round()} dp, '
          '${useCard ? cardName : 'Carteira'}, ${owner ?? 'Minha'}';

      final fits = indicator == 0 ? 'sem rolar' : 'rolando só o miolo';
      final maxScroll = indicator == 0 ? 0 : 48;

      testWidgets('T06 cabe em 360 x 640 $fits, $state', (tester) async {
        final db = openTestDatabase();
        await addCardAndRestaurantsBudget(db);
        if (owner != null) {
          await PeopleRepository(
            db,
          ).create(name: owner, now: DateTime.utc(2026));
        }
        await pumpApp(tester, db);
        await resize(tester, width: 360, height: 640, indicator: indicator);
        await openSheet(tester);
        await tapAndSettle(
          tester,
          find.byKey(const Key('category-$restaurants')),
        );
        if (useCard) await pickCard(tester);
        if (owner != null) {
          final pill = find.byKey(const Key('lancar-owner'));
          await tester.ensureVisible(pill);
          await settle(tester);
          await tapAndSettle(tester, pill);
          await tapAndSettle(tester, find.text(owner));
          expect(inSheet('De $owner'), findsOneWidget);
        }
        middlePosition(tester).jumpTo(0);
        await typeAmount(tester, '1250');
        await settle(tester);

        for (final name in ['Lazer', 'Compras', restaurants]) {
          expect(find.byKey(Key('category-$name')), findsOneWidget);
        }
        expect(find.byKey(const Key('category-more')), findsOneWidget);
        expect(find.textContaining('$restaurants: R\$ 0,00'), findsOneWidget);
        expect(
          middlePosition(tester).maxScrollExtent,
          lessThanOrEqualTo(maxScroll),
        );

        await tapAndSettle(tester, saveAndNew);

        final confirmation = inSheet('$restaurants: R\$ 12,50 salvo');
        expect(confirmation, findsOneWidget);
        expect(
          middlePosition(tester).maxScrollExtent,
          lessThanOrEqualTo(maxScroll),
        );
        expect(
          tester.getRect(confirmation).bottom,
          lessThan(tester.getRect(find.byKey(const Key('category-more'))).top),
        );
        expect(tester.takeException(), isNull);
        expect(tester.getRect(save).bottom, lessThanOrEqualTo(640 - indicator));
        await unmountApp(tester);
      });
    }
  }

  for (final size in const [Size(640, 360), Size(800, 360)]) {
    testWidgets(
      'T06 girar para ${size.width.round()} x ${size.height.round()} mantém o '
      'valor e o Salvar fica alcançável rolando',
      (tester) async {
        final db = await start(tester);
        await typeAmount(tester, '3700');
        await tapAndSettle(tester, lazer);

        await resize(tester, width: size.width, height: size.height);

        expect(tester.takeException(), isNull);
        expect(inSheet(r'R$ 37,00'), findsOneWidget);
        await tester.ensureVisible(save);
        await settle(tester);
        expect(tester.getRect(save).bottom, lessThanOrEqualTo(size.height));
        await tapAndSettle(tester, save);
        expect((await rows(db)).single.amountCents, -3700);
        await unmountApp(tester);
      },
    );
  }

  for (final height in [640.0, 480.0]) {
    testWidgets('T06 em 320 x ${height.round()} dp a 200% rola sem estourar', (
      tester,
    ) async {
      final db = openTestDatabase();
      await addCardAndRestaurantsBudget(db);
      await pumpApp(tester, db);
      await openSheet(tester);
      await tapAndSettle(
        tester,
        find.byKey(const Key('category-$restaurants')),
      );
      await typeAmount(tester, '1250');

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await resize(tester, width: 320, height: height);

      expect(tester.takeException(), isNull);
      expect(
        middlePosition(tester).maxScrollExtent,
        height == 640 ? greaterThan(0) : 0,
      );
      await tester.ensureVisible(saveAndNew);
      await settle(tester);
      await tapAndSettle(tester, saveAndNew);

      expect(tester.takeException(), isNull);
      expect(await rows(db), hasLength(1));
      final confirmation = tester.getRect(
        inSheet('$restaurants: R\$ 12,50 salvo'),
      );
      expect(confirmation.top, greaterThanOrEqualTo(0));
      expect(confirmation.bottom, lessThanOrEqualTo(height));
      await unmountApp(tester);
    });
  }

  testWidgets('T06 falha ao salvar avisa na folha e mantém o formulário', (
    tester,
  ) async {
    final db = openTestDatabase();
    await pumpApp(
      tester,
      db,
      overrides: [
        transactionsRepositoryProvider.overrideWithValue(
          _FailingSaveRepository(db),
        ),
      ],
    );
    await openSheet(tester);
    await typeAmount(tester, '1250');
    await tapAndSettle(tester, lazer);

    for (final button in [save, saveAndNew]) {
      await tapAndSettle(tester, button);

      expect(inSheet('Não consegui salvar.'), findsOneWidget);
      expect(find.textContaining('disco cheio'), findsNothing);
      expect(inSheet(r'R$ 12,50'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await typeAmount(tester, '3');
    await settle(tester);
    expect(find.text('Não consegui salvar.'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R9.8 a descrição dos detalhes preenche a categoria', (
    tester,
  ) async {
    final db = await start(tester);
    await typeAmount(tester, '2000');

    await tapAndSettle(tester, detailsPill);
    await tester.enterText(description, 'Uber');
    await settle(tester);
    await tapAndSettle(tester, find.text('Pronto'));
    await tapAndSettle(tester, save);

    final categories = await CategoriesRepository(db).systemIds();
    expect(
      (await rows(db)).single.categoryId,
      categories[SystemCategory.transport],
    );
    await unmountApp(tester);
  });

  testWidgets('R9.9 tocar na sugestão preenche a descrição', (tester) async {
    final db = await start(tester);
    await typeAmount(tester, '2000');
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, detailsPill);
    await tester.enterText(description, 'Cinemark');
    await tapAndSettle(tester, find.text('Pronto'));
    await tapAndSettle(tester, saveAndNew);

    await typeAmount(tester, '3000');
    await tapAndSettle(tester, detailsPill);
    await tester.enterText(description, 'Cin');
    await settle(tester);
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Cinemark'));
    expect(tester.widget<TextField>(description).controller!.text, 'Cinemark');
    await tapAndSettle(tester, find.text('Pronto'));
    await tapAndSettle(tester, save);

    expect((await rows(db)).map((r) => r.cleanDescription), [
      'Cinemark',
      'Cinemark',
    ]);
    await unmountApp(tester);
  });
}
