import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/budgets/application/tracking_service.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';

import '../support/test_database.dart';

final oct = YearMonth(2026, 10);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late DateTime now;
  late TrackingService service;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    now = DateTime.utc(2026, 10, 19, 12);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    service = container.read(trackingServiceProvider);
    cat = await CategoriesRepository(db).systemIds();
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<Budget>> budgets() => BudgetsRepository(db).all();
  Future<bool> tracked(SystemCategory c) async =>
      (await CategoriesRepository(db).byId(cat[c]!))!.tracked;

  test('R10.1 cria o teto a partir do mês corrente', () async {
    await service.setBudget(
      cat[SystemCategory.leisure]!,
      const BudgetTarget.fixed(45000),
    );
    final [budget] = await budgets();
    expect(budget.kind, BudgetKind.fixedAmount);
    expect(budget.amountCents, 45000);
    expect(budget.validFrom, oct);
    expect(budget.validUntil, isNull);
  });

  test(
    'R10.6 trocar no mês seguinte encerra o anterior sem reescrevê-lo',
    () async {
      final leisure = cat[SystemCategory.leisure]!;
      await service.setBudget(leisure, const BudgetTarget.fixed(45000));
      now = DateTime.utc(2026, 11, 3);
      await service.setBudget(leisure, const BudgetTarget.percent(1000));
      final all = await budgets();
      expect(activeBudget(leisure, oct, all)!.amountCents, 45000);
      expect(
        activeBudget(leisure, YearMonth(2026, 11), all)!.basisPoints,
        1000,
      );
      expect(all, hasLength(2));
    },
  );

  test('R10.6 trocar no mesmo mês substitui, sem deixar dois', () async {
    final leisure = cat[SystemCategory.leisure]!;
    await service.setBudget(leisure, const BudgetTarget.fixed(45000));
    await service.setBudget(leisure, const BudgetTarget.fixed(50000));
    final [budget] = await budgets();
    expect(budget.amountCents, 50000);
  });

  test('R3.3 categoria não acompanhada não recebe teto', () async {
    await expectLater(
      service.setBudget(
        cat[SystemCategory.groceries]!,
        const BudgetTarget.fixed(80000),
      ),
      throwsA(isA<TrackingRejected>()),
    );
    expect(await budgets(), isEmpty);
  });

  test('teto zero é recusado', () async {
    await expectLater(
      service.setBudget(
        cat[SystemCategory.leisure]!,
        const BudgetTarget.fixed(0),
      ),
      throwsA(isA<TrackingRejected>()),
    );
  });

  test('R3.4 deixar de acompanhar encerra o teto', () async {
    final leisure = cat[SystemCategory.leisure]!;
    await service.setBudget(leisure, const BudgetTarget.fixed(45000));
    now = DateTime.utc(2026, 11, 3);
    await service.setTracked(leisure, tracked: false);
    expect(await tracked(SystemCategory.leisure), isFalse);
    final all = await budgets();
    expect(activeBudget(leisure, YearMonth(2026, 11), all), isNull);
    expect(activeBudget(leisure, oct, all), isNotNull);
  });

  test('R3.6 / §6 entrada e categoria técnica não são acompanhadas', () async {
    for (final c in [SystemCategory.salary, SystemCategory.feesAndInterest]) {
      await expectLater(
        service.setTracked(cat[c]!, tracked: true),
        throwsA(isA<TrackingRejected>()),
        reason: c.name,
      );
      expect(await tracked(c), isFalse);
    }
  });

  test('R3.1 acompanhar uma categoria de gasto', () async {
    await service.setTracked(cat[SystemCategory.groceries]!, tracked: true);
    expect(await tracked(SystemCategory.groceries), isTrue);
  });

  test('"Sem teto" mantém a categoria acompanhada', () async {
    final leisure = cat[SystemCategory.leisure]!;
    await service.setBudget(leisure, const BudgetTarget.fixed(45000));
    await service.clearBudget(leisure);
    expect(await budgets(), isEmpty);
    expect(await tracked(SystemCategory.leisure), isTrue);
  });
}
