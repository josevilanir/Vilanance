import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/analysis/application/analysis_providers.dart';
import 'package:vilanance/budgets/application/budgets_screen_providers.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/home/application/home_providers.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/transactions/application/transactions_list_providers.dart';

import '../support/share_fixtures.dart';
import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late PeopleRepository people;
  late String wallet;
  late String ana;
  late String restaurants;
  final today = DateTime.utc(2026, 10, 19, 12);

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    people = PeopleRepository(db);
    wallet = (await AccountsRepository(db).wallet()).id;
    ana = await people.create(name: 'Ana', now: DateTime.utc(2026, 10, 1));
    restaurants = (await CategoriesRepository(
      db,
    ).systemIds())[SystemCategory.restaurants]!;
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<T> load<T>(FutureProvider<T> provider) {
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
  }

  Future<void> splitDinner({required int othersCents}) async {
    await insertManualEntry(
      db,
      id: 'jantar',
      accountId: wallet,
      cents: 9000,
      date: DateTime.utc(2026, 10, 5),
      categoryId: restaurants,
    );
    await insertManualEntry(
      db,
      id: 'cafe',
      accountId: wallet,
      cents: 2000,
      date: DateTime.utc(2026, 10, 6),
      categoryId: restaurants,
    );
    if (othersCents > 0) {
      await people.replaceShares('jantar', [PersonShare(ana, -othersCents)]);
    }
  }

  test('R19.2 o gasto do dono é o mesmo no Início, Tetos, Análise e '
      'Extrato', () async {
    await splitDinner(othersCents: 3000);

    final home = await load(homeDataProvider);
    final budgets = await load(budgetsScreenProvider);
    final analysis = await load(analysisProvider);
    final list = await load(transactionGroupsProvider);

    const ownSpent = 6000 + 2000;
    expect(home.summary.spentCents, ownSpent);
    expect(home.summary.othersSpentCents, 3000);
    final line = [
      ...budgets.tracked,
      ...budgets.untracked,
    ].firstWhere((l) => l.category.id == restaurants);
    expect(line.spentCents, ownSpent);
    expect(analysis.totalCents(LedgerSide.expense), ownSpent);
    expect(
      analysis.sumCents(
        LedgerSide.expense,
        analysis.counted(LedgerSide.expense),
      ),
      ownSpent,
    );
    expect(list.spentCents, ownSpent);
    expect(
      [for (final g in list.groups) g.totalCents],
      [-2000, -6000],
      reason:
          'o total do dia é a parte do dono, do dia mais recente ao mais '
          'antigo',
    );
  });

  test('R19.2 sem divisão o total do dia continua o valor cheio', () async {
    await splitDinner(othersCents: 0);

    final list = await load(transactionGroupsProvider);

    expect([for (final g in list.groups) g.totalCents], [-2000, -9000]);
  });

  test('R19.2 mês só com a compra de outra pessoa não parece vazio', () async {
    await insertManualEntry(
      db,
      id: 'jantar',
      accountId: wallet,
      cents: 9000,
      date: DateTime.utc(2026, 10, 5),
      categoryId: restaurants,
    );
    await people.replaceShares('jantar', [PersonShare(ana, -9000)]);

    final home = await load(homeDataProvider);

    expect(home.summary.spentCents, 0);
    expect(home.summary.othersSpentCents, 9000);
    expect(home.isEmpty, isFalse);
  });

  test('R19.2 a Análise não lista compra só de outra pessoa', () async {
    await splitDinner(othersCents: 9000);

    final analysis = await load(analysisProvider);

    expect(
      [for (final e in analysis.counted(LedgerSide.expense)) e.id],
      ['cafe'],
    );
  });

  test('R19.2 mês sem lançamento nenhum continua vazio', () async {
    final home = await load(homeDataProvider);

    expect(home.isEmpty, isTrue);
  });

  test('R19.2 mês passado só com a parte de outra pessoa entra na média '
      'dos tetos', () async {
    await insertManualEntry(
      db,
      id: 'jantar',
      accountId: wallet,
      cents: 9000,
      date: DateTime.utc(2026, 9, 5),
      categoryId: restaurants,
    );
    await people.replaceShares('jantar', [PersonShare(ana, -9000)]);

    final budgets = await load(budgetsScreenProvider);

    final line = [
      ...budgets.tracked,
      ...budgets.untracked,
    ].firstWhere((l) => l.category.id == restaurants);
    expect(line.averageCents, 0);
  });

  test('R15.2 mês passado só com aporte entra na média dos tetos', () async {
    await insertManualEntry(
      db,
      id: 'aporte',
      accountId: wallet,
      cents: 9000,
      date: DateTime.utc(2026, 9, 5),
      categoryId: investmentCategoryId,
    );

    final budgets = await load(budgetsScreenProvider);

    final line = [
      ...budgets.tracked,
      ...budgets.untracked,
    ].firstWhere((l) => l.category.id == restaurants);
    expect(line.averageCents, 0);
  });

  test(
    'R19.2 mês passado sem lançamento não entra na média dos tetos',
    () async {
      final budgets = await load(budgetsScreenProvider);

      final line = [
        ...budgets.tracked,
        ...budgets.untracked,
      ].firstWhere((l) => l.category.id == restaurants);
      expect(line.averageCents, isNull);
    },
  );
}
