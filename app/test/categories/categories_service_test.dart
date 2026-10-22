import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/budgets/application/tracking_service.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/application/categories_service.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late CategoriesService service;
  late CategoriesRepository categories;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 19)),
      ],
    );
    service = container.read(categoriesServiceProvider);
    categories = CategoriesRepository(db);
    cat = await categories.systemIds();
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('T09 cria categoria de gasto, não acompanhada', () async {
    final id = await service.create(
      name: ' Academia ',
      nature: CategoryNature.expense,
      colorHue: 330,
    );
    final row = (await categories.byId(id))!;
    expect(row.name, 'Academia');
    expect(row.colorHue, 330);
    expect(row.tracked, isFalse);
    expect(row.systemKey, isNull);
  });

  test('nome vazio ou repetido (sem acento e caixa) é recusado', () async {
    for (final name in ['  ', 'lazer', 'MERCADO']) {
      await expectLater(
        service.create(name: name, nature: CategoryNature.expense),
        throwsA(isA<CategoryRejected>()),
        reason: name,
      );
    }
    // Mesmo nome em outra natureza pode.
    await service.create(name: 'Lazer', nature: CategoryNature.income);
  });

  test('§6 sistema pode ser renomeada e recolorida', () async {
    final leisure = cat[SystemCategory.leisure]!;
    await service.update(leisure, name: 'Diversão', colorHue: 50);
    final row = (await categories.byId(leisure))!;
    expect(row.name, 'Diversão');
    expect(row.colorHue, 50);
    expect(row.systemKey, SystemCategory.leisure);
  });

  test('R3.4 arquivar deixa de acompanhar e encerra o teto', () async {
    final leisure = cat[SystemCategory.leisure]!;
    await container
        .read(trackingServiceProvider)
        .setBudget(leisure, const BudgetTarget.fixed(45000));
    await service.archive(leisure);
    final row = (await categories.byId(leisure))!;
    expect(row.archived, isTrue);
    expect(row.tracked, isFalse);
    expect(await BudgetsRepository(db).all(), isEmpty);
  });

  test('T09 as que recebem lançamentos sozinhas não são arquivadas', () async {
    await expectLater(
      service.archive(cat[SystemCategory.other]!),
      throwsA(isA<CategoryRejected>()),
    );
    expect(
      (await categories.byId(cat[SystemCategory.other]!))!.archived,
      isFalse,
    );
  });
}
