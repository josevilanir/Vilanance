import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/onboarding/application/onboarding_service.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late OnboardingService service;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 19, 12)),
      ],
    );
    service = container.read(onboardingServiceProvider);
    cat = await CategoriesRepository(db).systemIds();
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<Set<SystemCategory>> trackedNow() async {
    final ids = await CategoriesRepository(db).trackedIds();
    return {
      for (final MapEntry(:key, :value) in cat.entries)
        if (ids.contains(value)) key,
    };
  }

  test(
    'sem mexer em nada: só a Carteira, R3.2 padrão e onboarding feito',
    () async {
      await service.complete(const OnboardingDraft());
      final accounts = await AccountsRepository(db).active();
      expect(accounts.map((a) => a.kind), [AccountKind.wallet]);
      expect(await trackedNow(), {
        SystemCategory.restaurants,
        SystemCategory.leisure,
        SystemCategory.shopping,
      });
      final settings = await SettingsRepository(db).get();
      expect(settings.onboardingDone, isTrue);
      expect(settings.biometricsEnabled, isFalse);
    },
  );

  test('T01 grava contas, acompanhamento, tetos, renda e biometria', () async {
    await service.complete(
      OnboardingDraft(
        biometrics: true,
        accounts: [
          accountPresets[0].withDays(closingDay: 25, dueDay: 2),
          accountPresets[3],
        ],
        tracked: {cat[SystemCategory.leisure]!, cat[SystemCategory.groceries]!},
        budgets: {cat[SystemCategory.leisure]!: 45000},
        referenceIncomeCents: 800000,
      ),
    );
    final accounts = await AccountsRepository(db).active();
    final card = accounts.singleWhere((a) => a.name == 'Nubank Cartão');
    expect((card.closingDay, card.dueDay), (25, 2));
    expect(accounts.map((a) => a.name), contains('BB Corrente'));

    expect(await trackedNow(), {
      SystemCategory.leisure,
      SystemCategory.groceries,
    });
    final [budget] = await BudgetsRepository(db).all();
    expect(budget.categoryId, cat[SystemCategory.leisure]);
    expect(budget.amountCents, 45000);
    expect(budget.validFrom, YearMonth(2026, 10));

    final settings = await SettingsRepository(db).get();
    expect(settings.referenceIncomeCents, 800000);
    expect(settings.biometricsEnabled, isTrue);
  });

  test('teto de categoria desligada no passo 4 é ignorado', () async {
    await service.complete(
      OnboardingDraft(
        tracked: {cat[SystemCategory.restaurants]!},
        budgets: {cat[SystemCategory.leisure]!: 45000},
      ),
    );
    expect(await BudgetsRepository(db).all(), isEmpty);
  });

  test('cartão sem os dias não grava nada', () async {
    await expectLater(
      service.complete(OnboardingDraft(accounts: [accountPresets[0]])),
      throwsArgumentError,
    );
    expect(await AccountsRepository(db).active(), hasLength(1));
    expect((await SettingsRepository(db).get()).onboardingDone, isFalse);
  });

  test('copyWith limpa a renda de referência com Value(null)', () {
    const draft = OnboardingDraft(referenceIncomeCents: 100);
    expect(
      draft
          .copyWith(referenceIncomeCents: const Value(null))
          .referenceIncomeCents,
      isNull,
    );
    expect(draft.copyWith(biometrics: true).referenceIncomeCents, 100);
  });
}
