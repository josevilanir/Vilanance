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

  setUp(() {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 19, 12)),
      ],
    );
    service = container.read(onboardingServiceProvider);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test(
    'sem mexer em nada: só a Carteira, R3.2 padrão e onboarding feito',
    () async {
      await service.complete(const OnboardingDraft());
      final accounts = await AccountsRepository(db).active();
      expect(accounts.map((a) => a.kind), [AccountKind.wallet]);

      final categories = CategoriesRepository(db);
      final cat = await categories.systemIds();
      expect(await categories.trackedIds(), {
        cat[SystemCategory.restaurants],
        cat[SystemCategory.leisure],
        cat[SystemCategory.shopping],
      });
      // Tetos e renda se configuram depois, em T12.
      expect(await BudgetsRepository(db).all(), isEmpty);
      final settings = await SettingsRepository(db).get();
      expect(settings.referenceIncomeCents, isNull);
      expect(settings.onboardingDone, isTrue);
      expect(settings.biometricsEnabled, isFalse);
    },
  );

  test('T01 grava contas e biometria', () async {
    await service.complete(
      OnboardingDraft(
        biometrics: true,
        accounts: [
          accountPresets[0].withDays(closingDay: 25, dueDay: 2),
          accountPresets[3],
        ],
      ),
    );
    final accounts = await AccountsRepository(db).active();
    final card = accounts.singleWhere((a) => a.name == 'Nubank Cartão');
    expect((card.closingDay, card.dueDay), (25, 2));
    expect(accounts.map((a) => a.name), contains('BB Corrente'));
    expect((await SettingsRepository(db).get()).biometricsEnabled, isTrue);
  });

  test('cartão sem os dias não grava nada', () async {
    await expectLater(
      service.complete(OnboardingDraft(accounts: [accountPresets[0]])),
      throwsArgumentError,
    );
    expect(await AccountsRepository(db).active(), hasLength(1));
    expect((await SettingsRepository(db).get()).onboardingDone, isFalse);
  });
}
