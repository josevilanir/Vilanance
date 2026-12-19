import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/presentation/account_fields.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/money_input.dart';
import 'package:vilanance/transactions/presentation/lancar/amount_field.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

typedef FieldCase = ({String name, Widget field, Finder finder});

void main() {
  setUpAll(initDateFormats);

  const outside = Key('fora');

  Future<void> pumpField(WidgetTester tester, Widget field) =>
      tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: Column(
              children: [
                field,
                const Text('fora', key: outside),
              ],
            ),
          ),
        ),
      );

  final cases = <FieldCase>[
    (
      name: 'T06 valor',
      field: AmountField(cents: 0, onChanged: (_) {}),
      finder: find.byType(TextField),
    ),
    (
      name: 'T12 dinheiro',
      field: MoneyField(cents: null, onChanged: (_) {}),
      finder: find.byType(TextField),
    ),
    (
      name: 'T08 dia do cartão',
      field: BillingDayField(label: 'Fecha dia', initial: 5, onChanged: (_) {}),
      finder: find.byType(TextFormField),
    ),
  ];

  for (final c in cases) {
    testWidgets('${c.name}: tocar fora fecha o teclado numérico', (
      tester,
    ) async {
      await pumpField(tester, c.field);
      await tester.tap(c.finder);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.tap(find.byKey(outside));
      await tester.pump();

      expect(tester.testTextInput.isVisible, isFalse);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('${c.name}: no Android tocar fora não muda o teclado', (
      tester,
    ) async {
      await pumpField(tester, c.field);
      await tester.tap(c.finder);
      await tester.pump();

      await tester.tap(find.byKey(outside));
      await tester.pump();

      expect(tester.testTextInput.isVisible, isTrue);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  group('T12 percentual do editor de teto', () {
    late AppDatabase db;

    setUp(() async {
      db = openTestDatabase();
      final leisure = (await CategoriesRepository(
        db,
      ).systemIds())[SystemCategory.leisure]!;
      await SettingsRepository(
        db,
      ).update(const AppSettingsCompanion(referenceIncomeCents: Value(800000)));
      await BudgetsRepository(db).insert(
        Budget(
          id: 'lazer',
          categoryId: leisure,
          kind: BudgetKind.fixedAmount,
          amountCents: 45000,
          validFrom: YearMonth(2026, 1),
        ),
      );
    });

    Future<void> openPercentField(WidgetTester tester) async {
      await pumpApp(tester, db);
      await tester.tap(find.text('Gerenciar'));
      await settle(tester);
      await tester.tap(find.text('Lazer').last);
      await settle(tester);
      await tester.tap(find.text('Percentual'));
      await settle(tester);
      await tester.tap(find.byKey(const Key('teto-percentual')));
      await settle(tester);
      expect(tester.testTextInput.isVisible, isTrue);
    }

    testWidgets('tocar fora fecha o teclado numérico', (tester) async {
      await openPercentField(tester);

      await tester.tap(find.text('Teto de Lazer'));
      await settle(tester);

      expect(tester.testTextInput.isVisible, isFalse);
      await unmountApp(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('no Android tocar fora não muda o teclado', (tester) async {
      await openPercentField(tester);

      await tester.tap(find.text('Teto de Lazer'));
      await settle(tester);

      expect(tester.testTextInput.isVisible, isTrue);
      await unmountApp(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  });
}
