import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';
import '../support/type_amount.dart';

final oct = YearMonth(2026, 10);

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late Map<SystemCategory, String> cat;
  late String wallet;

  Future<void> spend(SystemCategory category, int cents, DateTime date) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: 'tx-${category.name}-${date.month}-$cents',
          accountId: wallet,
          origin: TransactionOrigin.manual,
          purchaseDate: date,
          competence: YearMonth.of(date),
          cleanDescription: 'Gasto',
          amountCents: -cents,
          type: TransactionType.purchase,
          categoryId: Value(cat[category]),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.none),
          createdAt: date,
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    cat = await CategoriesRepository(db).systemIds();
    wallet = (await AccountsRepository(db).wallet()).id;
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(referenceIncomeCents: Value(800000)));
    final budgets = BudgetsRepository(db);
    await budgets.insert(
      Budget(
        id: 'lazer',
        categoryId: cat[SystemCategory.leisure]!,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
    await budgets.insert(
      Budget(
        id: 'restaurantes',
        categoryId: cat[SystemCategory.restaurants]!,
        kind: BudgetKind.percentOfIncome,
        basisPoints: 1000,
        validFrom: YearMonth(2026, 1),
      ),
    );
    await spend(SystemCategory.leisure, 28000, DateTime.utc(2026, 10, 5));
    await spend(SystemCategory.leisure, 10000, DateTime.utc(2026, 9, 12));
    await spend(SystemCategory.groceries, 31000, DateTime.utc(2026, 10, 6));
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Gerenciar'));
    await settle(tester);
    expect(find.text('Tetos e acompanhamento'), findsOneWidget);
  }

  Future<void> openEditor(WidgetTester tester, String category) async {
    await tester.tap(find.text(category).last);
    await settle(tester);
    expect(find.text('Teto de $category'), findsOneWidget);
  }

  final amountButton = find.byKey(const Key('teto-valor'));
  final percentField = find.byKey(const Key('teto-percentual'));

  Future<void> typeLimit(WidgetTester tester, String digits) async {
    await tester.tap(amountButton);
    await settle(tester);
    await typeAmount(tester, digits);
    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);
  }

  Finder handleOf(SystemCategory category) =>
      find.byKey(ValueKey(('limit-handle', cat[category]!)));

  Future<void> dragLimit(
    WidgetTester tester,
    SystemCategory category, {
    required int byCents,
    required int scaleCents,
  }) async {
    const sheetPadding = 24.0;
    const track = 412 - 2 * sheetPadding - 48;
    const beyondSlop = Offset(60, 0);
    final gesture = await tester.startGesture(
      tester.getCenter(handleOf(category)),
    );
    await gesture.moveBy(beyondSlop);
    await gesture.moveBy(Offset(byCents / scaleCents * track, 0) - beyondSlop);
    await gesture.up();
    await settle(tester);
  }

  String percentTyped(WidgetTester tester) =>
      tester.widget<TextField>(percentField).controller!.text;

  Future<Budget?> storedNow(SystemCategory category) async =>
      activeBudget(cat[category]!, oct, await BudgetsRepository(db).all());

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Salvar teto'));
    await settle(tester);
  }

  testWidgets('R10.12 T12 arrastar em valor fixo muda o rascunho e só "Salvar '
      'teto" grava', (tester) async {
    await open(tester);
    await openEditor(tester, 'Lazer');

    await dragLimit(
      tester,
      SystemCategory.leisure,
      byCents: 5000,
      scaleCents: 90000,
    );
    expect(find.text(r'R$ 500,00 por mês'), findsOneWidget);
    expect(find.text('= 6,25% da base'), findsOneWidget);
    expect((await storedNow(SystemCategory.leisure))!.amountCents, 45000);

    await save(tester);
    expect((await storedNow(SystemCategory.leisure))!.amountCents, 50000);
    await unmountApp(tester);
  });

  testWidgets('R10.12 T12 arrastar em percentual: campo, conversão e gravado '
      'iguais', (tester) async {
    await open(tester);
    await openEditor(tester, 'Restaurantes e Delivery');

    await dragLimit(
      tester,
      SystemCategory.restaurants,
      byCents: 3000,
      scaleCents: 160000,
    );
    expect(percentTyped(tester), '10,38');
    expect(find.text(r'= R$ 830,40 por mês'), findsOneWidget);
    expect((await storedNow(SystemCategory.restaurants))!.basisPoints, 1000);

    await save(tester);
    final stored = await storedNow(SystemCategory.restaurants);
    expect(stored!.kind, BudgetKind.percentOfIncome);
    expect(stored.basisPoints, 1038);
    await unmountApp(tester);
  });

  testWidgets('R10.12 T12 digitar o percentual move a alça', (tester) async {
    await open(tester);
    await openEditor(tester, 'Restaurantes e Delivery');
    final semantics = tester.ensureSemantics();

    await tester.enterText(percentField, '12,34');
    await settle(tester);

    expect(
      tester.getSemantics(handleOf(SystemCategory.restaurants)).value,
      r'R$ 987,20',
    );
    await save(tester);
    expect((await storedNow(SystemCategory.restaurants))!.basisPoints, 1234);
    semantics.dispose();
    await unmountApp(tester);
  });

  for (final (name, past, current, expected) in [
    ('na média', 12345, 9000, r'R$ 123,45 por mês'),
    ('sem média, no gasto do mês', 0, 9000, r'R$ 90,00 por mês'),
    ('sem média nem gasto, em R\$ 200', 0, 0, r'R$ 200,00 por mês'),
  ]) {
    testWidgets('T12 sem teto, a alça começa $name', (tester) async {
      if (past > 0) {
        await spend(SystemCategory.shopping, past, DateTime.utc(2026, 9, 12));
      }
      if (current > 0) {
        await spend(
          SystemCategory.shopping,
          current,
          DateTime.utc(2026, 10, 5),
        );
      }
      await open(tester);
      await openEditor(tester, 'Compras');

      expect(find.text(expected), findsOneWidget);
      expect(handleOf(SystemCategory.shopping), findsOneWidget);
      expect(await storedNow(SystemCategory.shopping), isNull);
      await unmountApp(tester);
    });
  }

  testWidgets('T12 trocar o tipo leva o limite que está na tela', (
    tester,
  ) async {
    await open(tester);
    await openEditor(tester, 'Lazer');
    await dragLimit(
      tester,
      SystemCategory.leisure,
      byCents: 35000,
      scaleCents: 90000,
    );
    expect(find.text(r'R$ 800,00 por mês'), findsOneWidget);

    await tester.tap(find.text('Percentual'));
    await settle(tester);
    expect(percentTyped(tester), '10');

    await tester.enterText(percentField, '5');
    await settle(tester);
    await tester.tap(find.text('Valor fixo'));
    await settle(tester);
    expect(find.text(r'R$ 400,00 por mês'), findsOneWidget);
    await unmountApp(tester);
  });

  for (final (name, hasBase, typed) in [
    ('sem base', false, '10'),
    ('com o campo apagado', true, ''),
  ]) {
    testWidgets('T12 passar por Percentual $name não troca o valor fixo', (
      tester,
    ) async {
      if (!hasBase) {
        await SettingsRepository(
          db,
        ).update(const AppSettingsCompanion(referenceIncomeCents: Value(null)));
      }
      await open(tester);
      await openEditor(tester, 'Lazer');

      await tester.tap(find.text('Percentual'));
      await settle(tester);
      await tester.enterText(percentField, typed);
      await settle(tester);
      await tester.tap(find.text('Valor fixo'));
      await settle(tester);

      expect(
        find.descendant(
          of: amountButton,
          matching: find.text(r'R$ 450,00 por mês'),
        ),
        findsOneWidget,
      );
      await save(tester);
      expect((await storedNow(SystemCategory.leisure))!.amountCents, 45000);
      await unmountApp(tester);
    });
  }

  testWidgets('R10.12 T12 percentual sem base fica só com o campo', (
    tester,
  ) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(referenceIncomeCents: Value(null)));
    await open(tester);
    await openEditor(tester, 'Restaurantes e Delivery');

    expect(percentTyped(tester), '10');
    expect(handleOf(SystemCategory.restaurants), findsNothing);
    await tester.enterText(percentField, '15');
    await settle(tester);
    await save(tester);
    expect((await storedNow(SystemCategory.restaurants))!.basisPoints, 1500);
    await unmountApp(tester);
  });

  testWidgets('R13.5 T12 no modo discreto o editor não mostra nem fala valor', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await open(tester);
    final money = RegExp(r'\d+,\d{2}');

    for (final category in ['Lazer', 'Restaurantes e Delivery']) {
      await openEditor(tester, category);
      expect(find.textContaining('Média dos últimos 3 meses'), findsOneWidget);
      final gesture = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Alça do limite de $category')),
      );
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(find.text(r'R$ ••••'), findsWidgets, reason: 'valor no dedo');
      expect(find.textContaining(money), findsNothing);
      expect(find.textContaining('da base'), findsNothing);
      await gesture.up();
      await settle(tester);

      expect(find.textContaining(money).hitTestable(), findsNothing);
      expect(find.bySemanticsLabel(money), findsNothing);
      final handle = tester.getSemantics(
        find.bySemanticsLabel('Alça do limite de $category'),
      );
      for (final value in [
        handle.value,
        handle.increasedValue,
        handle.decreasedValue,
      ]) {
        expect(value, isNot(contains(money)));
      }
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
    }
    semantics.dispose();
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T12 o editor se lê em 320 dp a ${scale}x', (tester) async {
      await open(tester);
      await openEditor(tester, 'Lazer');
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);

      expect(tester.takeException(), isNull);
      const value = r'R$ 450,00 por mês';
      expectWholeWords(
        tester,
        find.descendant(of: amountButton, matching: find.text(value)),
        value,
      );
      expect(tester.getSize(amountButton).height, greaterThanOrEqualTo(48));
      await tester.ensureVisible(find.text('Salvar teto'));
      await settle(tester);
      expect(find.text('Salvar teto').hitTestable(), findsOneWidget);
      await unmountApp(tester);
    });
  }

  testWidgets('R10.3 cabeçalho mostra a base e a soma dos tetos', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(r'Renda de referência: R$ 8.000,00'), findsOneWidget);
    expect(find.text(r'Soma dos tetos: R$ 1.250,00'), findsOneWidget);
    expect(find.text(r'R$ 280,00 de R$ 450,00'), findsOneWidget);
    expect(find.text('10% das entradas'), findsOneWidget);
    expect(find.text('Sem teto'), findsOneWidget); // Compras
    expect(find.text(r'Neste mês: R$ 310,00'), findsOneWidget); // Mercado
    await unmountApp(tester);
  });

  testWidgets('R10.3 renda de referência: mudar, apagar e a base acompanha', (
    tester,
  ) async {
    Future<void> type(String typed) async {
      await tester.tap(find.text('Renda de referência'));
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('input-dialog-field')),
        typed,
      );
      await tester.tap(find.text('Salvar'));
      await settle(tester);
    }

    await open(tester);
    expect(find.text(r'R$ 8.000,00'), findsOneWidget);

    await type('500000');
    expect(find.text(r'R$ 5.000,00'), findsOneWidget);
    expect(find.text(r'Renda de referência: R$ 5.000,00'), findsOneWidget);
    expect((await SettingsRepository(db).get()).referenceIncomeCents, 500000);

    await type('');
    expect(find.text('Não informada'), findsOneWidget);
    // No cabeçalho e no teto de 10%, que ficou sem base.
    expect(find.text('Aguardando entradas'), findsNWidgets(2));
    expect((await SettingsRepository(db).get()).referenceIncomeCents, isNull);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Gerenciar'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto: a renda não aparece nem ao tocar', (
    tester,
  ) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await open(tester);
    expect(find.textContaining('8.000,00'), findsNothing);

    await tester.tap(find.text('Renda de referência'));
    await settle(tester);
    expect(find.byKey(const Key('input-dialog-field')), findsNothing);
    expect(find.textContaining('8.000,00'), findsNothing);
    expect(
      find.text('Desligue o modo discreto para editar a renda.'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto: sem renda, ainda dá para informar', (
    tester,
  ) async {
    await SettingsRepository(db).update(
      const AppSettingsCompanion(
        discreetMode: Value(true),
        referenceIncomeCents: Value(null),
      ),
    );
    await open(tester);
    await tester.tap(find.text('Renda de referência'));
    await settle(tester);
    expect(find.byKey(const Key('input-dialog-field')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R10.6 editor de valor fixo: conversão, média e vigência', (
    tester,
  ) async {
    await open(tester);
    await openEditor(tester, 'Lazer');
    // Só setembro tem dados entre os 3 meses anteriores.
    expect(find.text(r'Média dos últimos 3 meses: R$ 100,00'), findsOneWidget);
    expect(
      find.text('Vale a partir de outubro. Os meses anteriores não mudam.'),
      findsOneWidget,
    );
    await typeLimit(tester, '50037');
    expect(find.text(r'R$ 500,37 por mês'), findsOneWidget);
    await typeLimit(tester, '50000');
    expect(find.text('= 6,25% da base'), findsOneWidget);
    await tester.tap(find.text('Salvar teto'));
    await settle(tester);

    expect(find.text(r'R$ 280,00 de R$ 500,00'), findsOneWidget);
    final all = await BudgetsRepository(db).all();
    final leisure = cat[SystemCategory.leisure]!;
    expect(activeBudget(leisure, oct, all)!.amountCents, 50000);
    expect(activeBudget(leisure, YearMonth(2026, 9), all)!.amountCents, 45000);
    await unmountApp(tester);
  });

  testWidgets('R10.7 percentual: conversão e aviso acima de 100%', (
    tester,
  ) async {
    await open(tester);
    await openEditor(tester, 'Lazer');
    await tester.tap(find.text('Percentual'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('teto-percentual')), '95');
    await settle(tester);
    expect(find.text(r'= R$ 7.600,00 por mês'), findsOneWidget);
    expect(
      find.text('Os tetos em % passam de 100% das entradas.'),
      findsOneWidget,
    );
    // R10.7: pode salvar mesmo assim.
    await tester.tap(find.text('Salvar teto'));
    await settle(tester);
    expect(
      find.text('Os tetos em % passam de 100% das entradas.'),
      findsOneWidget,
    );
    expect(find.text('95% das entradas'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('"Sem teto" mantém a categoria acompanhada', (tester) async {
    await open(tester);
    await openEditor(tester, 'Lazer');
    await tester.tap(find.widgetWithText(TextButton, 'Sem teto'));
    await settle(tester);
    expect(find.text(r'R$ 280,00 de R$ 450,00'), findsNothing);
    expect(find.text('Sem teto'), findsNWidgets(2)); // Lazer e Compras
    await unmountApp(tester);
  });

  testWidgets('R3.4 deixar de acompanhar encerra o teto', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Ações de Lazer'));
    await settle(tester);
    await tester.tap(find.text('Deixar de acompanhar'));
    await settle(tester);
    await tester.tap(find.text('Deixar de acompanhar').last);
    await settle(tester);

    expect(find.text(r'Neste mês: R$ 280,00'), findsOneWidget);
    final all = await BudgetsRepository(db).all();
    expect(activeBudget(cat[SystemCategory.leisure]!, oct, all), isNull);
    await unmountApp(tester);
  });

  testWidgets('R3.1 acompanhar uma categoria não acompanhada', (tester) async {
    await open(tester);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Acompanhar Mercado'),
      200,
    );
    await tester.tap(find.bySemanticsLabel('Acompanhar Mercado'));
    await settle(tester);
    expect(find.text(r'Neste mês: R$ 310,00'), findsNothing);
    await tester.scrollUntilVisible(find.text(r'R$ 310,00'), -200);
    expect(find.text(r'R$ 310,00'), findsOneWidget);
    expect(find.text('Sem teto'), findsNWidgets(2)); // Mercado e Compras
    await unmountApp(tester);
  });
}
