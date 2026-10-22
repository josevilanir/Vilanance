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

  late AppDatabase db;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    cat = await CategoriesRepository(db).systemIds();
    await BudgetsRepository(db).insert(
      Budget(
        id: 'b',
        categoryId: cat[SystemCategory.leisure]!,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.tap(find.text('Categorias'));
    await settle(tester);
  }

  Finder switchOf(String name) => find.descendant(
    of: find.widgetWithText(ListTile, name),
    matching: find.byType(Switch),
  );

  testWidgets('T09 gasto com Acompanhar e teto; entrada sem interruptor', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(r'R$ 450,00 por mês'), findsOneWidget); // Lazer
    expect(find.text('Acompanhada · sem teto'), findsNWidgets(2));
    expect(tester.widget<Switch>(switchOf('Mercado')).value, isFalse);

    await tester.tap(find.text('Entradas'));
    await settle(tester);
    expect(find.text('Salário'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R3.1 / R3.4 interruptor acompanha e deixa de acompanhar', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(switchOf('Mercado'));
    await settle(tester);
    expect(tester.widget<Switch>(switchOf('Mercado')).value, isTrue);

    await tester.tap(switchOf('Lazer'));
    await settle(tester);
    expect(find.text(r'R$ 450,00 por mês'), findsNothing);
    expect(await BudgetsRepository(db).all(), hasLength(1)); // encerrado
    final tracked = await CategoriesRepository(db).trackedIds();
    expect(tracked, contains(cat[SystemCategory.groceries]));
    expect(tracked, isNot(contains(cat[SystemCategory.leisure])));
    await unmountApp(tester);
  });

  testWidgets('§6 / R3.6 categoria técnica não tem interruptor', (
    tester,
  ) async {
    await open(tester);
    await tester.dragUntilVisible(
      find.text('Tarifas e Juros'),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    expect(switchOf('Tarifas e Juros'), findsNothing);
    expect(find.text('Não pode ser acompanhada'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('T09 criar entrada, renomear e arquivar', (tester) async {
    await open(tester);
    await tester.tap(find.text('Entradas'));
    await settle(tester);
    await tester.tap(find.byTooltip('Nova categoria'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('categoria-nome')), 'Aluguel');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(find.text('Aluguel'), findsOneWidget);
    final created = (await CategoriesRepository(
      db,
    ).all()).singleWhere((c) => c.name == 'Aluguel');
    expect(created.nature, CategoryNature.income);

    await tester.tap(find.text('Aluguel'));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('categoria-nome')),
      'Aluguel recebido',
    );
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(find.text('Aluguel recebido'), findsOneWidget);

    await tester.tap(find.text('Aluguel recebido'));
    await settle(tester);
    await tester.tap(find.text('Arquivar'));
    await settle(tester);
    expect(find.text('Aluguel recebido'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('"Outros" não oferece Arquivar', (tester) async {
    await open(tester);
    await tester.dragUntilVisible(
      find.text('Outros'),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.ensureVisible(find.text('Outros'));
    await settle(tester);
    await tester.tap(find.text('Outros'));
    await settle(tester);
    expect(find.text('Editar categoria'), findsOneWidget);
    expect(find.text('Arquivar'), findsNothing);
    await unmountApp(tester);
  });
}
