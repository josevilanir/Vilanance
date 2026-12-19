import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('bottom-bar-launch')));
    await settle(tester);
  }

  Future<List<TransactionRow>> rows(AppDatabase db) =>
      db.select(db.transactions).get();

  testWidgets('T06 sem valor e sem categoria mostra os erros e não grava', (
    tester,
  ) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);
    await openSheet(tester);

    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect(find.text('Informe o valor'), findsOneWidget);
    expect(find.text('Escolha a categoria'), findsOneWidget);
    expect(await rows(db), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('T06 salvar grava na Carteira e Desfazer apaga', (tester) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);
    await openSheet(tester);

    await tester.enterText(find.byKey(const Key('lancar-amount')), '3700');
    await tester.tap(find.byKey(const Key('category-Lazer')));
    await settle(tester);
    expect(find.text('Dinheiro: não será conferido'), findsOneWidget);

    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text(r'Lazer: R$ 37,00 salvo'), findsOneWidget);
    final saved = (await rows(db)).single;
    expect(saved.amountCents, -3700);
    expect(saved.reconciliationStatus, ReconciliationStatus.none);

    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(await rows(db), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R10.9 prévia do teto ao digitar o valor', (tester) async {
    final db = openTestDatabase();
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
    await pumpApp(tester, db);
    await openSheet(tester);

    await tester.tap(find.byKey(const Key('category-Lazer')));
    await tester.enterText(find.byKey(const Key('lancar-amount')), '3700');
    await settle(tester);

    expect(
      find.text(r'Lazer: R$ 0,00 → R$ 37,00 de R$ 450,00 (8%)'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('Salvar e lançar outro mantém a sheet aberta e limpa o valor', (
    tester,
  ) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);
    await openSheet(tester);

    await tester.enterText(find.byKey(const Key('lancar-amount')), '1250');
    await tester.tap(find.byKey(const Key('category-Compras')));
    await tester.tap(find.text('Salvar e lançar outro'));
    await settle(tester);

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('12,50'), findsNothing);
    expect(await rows(db), hasLength(1));
    await unmountApp(tester);
  });

  const keyboard = 250.0;
  const pixelRatio = 3;
  final amount = find.byKey(const Key('lancar-amount'));
  final lazer = find.byKey(const Key('category-Lazer'));

  void setKeyboard(WidgetTester tester, {required bool open}) {
    tester.view.viewInsets = FakeViewPadding(
      bottom: open ? keyboard * pixelRatio : 0,
    );
  }

  bool amountHasFocus(WidgetTester tester) => tester
      .widget<EditableText>(
        find.descendant(of: amount, matching: find.byType(EditableText)),
      )
      .focusNode
      .hasFocus;

  Future<void> openWithKeyboard(WidgetTester tester, AppDatabase db) async {
    await pumpApp(tester, db);
    await openSheet(tester);
    setKeyboard(tester, open: true);
    await settle(tester);
    expect(tester.testTextInput.isVisible, isTrue);
  }

  testWidgets(
    'T06 tocar no chip com o teclado aberto fecha o teclado e seleciona na primeira vez',
    (tester) async {
      final db = openTestDatabase();
      await openWithKeyboard(tester, db);

      final touch = await tester.startGesture(tester.getCenter(lazer));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
      setKeyboard(tester, open: false);
      await settle(tester);
      await touch.up();
      await settle(tester);

      expect(tester.widget<ChoiceChip>(lazer).selected, isTrue);
      await unmountApp(tester);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'T06 no Android tocar no chip seleciona e mantém o teclado aberto',
    (tester) async {
      final db = openTestDatabase();
      await openWithKeyboard(tester, db);

      await tester.tap(lazer);
      await settle(tester);

      expect(tester.widget<ChoiceChip>(lazer).selected, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      await unmountApp(tester);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  Future<double> dragFromAmount(WidgetTester tester) async {
    final list = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(Scrollable),
    );
    await tester.drag(amount, const Offset(0, -150));
    await settle(tester);
    return tester.state<ScrollableState>(list.first).position.pixels;
  }

  testWidgets(
    'T06 arrastar a lista a partir do campo de valor fecha o teclado',
    (tester) async {
      final db = openTestDatabase();
      await openWithKeyboard(tester, db);

      final scrolled = await dragFromAmount(tester);

      expect(scrolled, greaterThan(0));
      expect(tester.testTextInput.isVisible, isFalse);
      await unmountApp(tester);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('T06 no Android arrastar a lista mantém o teclado aberto', (
    tester,
  ) async {
    final db = openTestDatabase();
    await openWithKeyboard(tester, db);

    final scrolled = await dragFromAmount(tester);

    expect(scrolled, greaterThan(0));
    expect(tester.testTextInput.isVisible, isTrue);
    await unmountApp(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'T06 Salvar e lançar outro fecha o teclado ao tocar e devolve o foco ao novo valor',
    (tester) async {
      final db = openTestDatabase();
      await pumpApp(tester, db);
      await openSheet(tester);
      await tester.enterText(amount, '1250');
      await tester.tap(find.byKey(const Key('category-Compras')));
      await settle(tester);
      expect(tester.testTextInput.isVisible, isFalse);

      await tester.tap(find.text('Salvar e lançar outro'));
      await settle(tester);

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(await rows(db), hasLength(1));
      expect(amountHasFocus(tester), isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      await unmountApp(tester);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
