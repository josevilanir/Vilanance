import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../accounts/data/accounts_repository.dart';
import '../budgets/data/budgets_repository.dart';
import '../categories/data/categories_repository.dart';
import '../import_batches/data/import_batches_repository.dart';
import '../import_batches/data/statements_repository.dart';
import '../merchant_rules/data/merchant_rules_repository.dart';
import '../notification_suggestions/data/suggestions_repository.dart';
import '../people/data/people_repository.dart';
import '../settings/data/settings_repository.dart';
import '../transactions/data/transactions_repository.dart';
import 'app_database.dart';

/// O banco aberto. Não tem valor próprio: `main()` sobrescreve com o banco
/// cifrado e os testes com o banco em memória.
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('appDatabaseProvider precisa de override'),
);

/// Relógio injetável: os testes fixam "hoje".
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final accountsRepositoryProvider = Provider(
  (ref) => AccountsRepository(ref.watch(appDatabaseProvider)),
);

final budgetsRepositoryProvider = Provider(
  (ref) => BudgetsRepository(ref.watch(appDatabaseProvider)),
);

final categoriesRepositoryProvider = Provider(
  (ref) => CategoriesRepository(ref.watch(appDatabaseProvider)),
);

final importBatchesRepositoryProvider = Provider(
  (ref) => ImportBatchesRepository(ref.watch(appDatabaseProvider)),
);

final merchantRulesRepositoryProvider = Provider(
  (ref) => MerchantRulesRepository(ref.watch(appDatabaseProvider)),
);

final suggestionsRepositoryProvider = Provider(
  (ref) => SuggestionsRepository(ref.watch(appDatabaseProvider)),
);

final peopleRepositoryProvider = Provider(
  (ref) => PeopleRepository(ref.watch(appDatabaseProvider)),
);

final settingsRepositoryProvider = Provider(
  (ref) => SettingsRepository(ref.watch(appDatabaseProvider)),
);

final statementsRepositoryProvider = Provider(
  (ref) => StatementsRepository(ref.watch(appDatabaseProvider)),
);

final transactionsRepositoryProvider = Provider(
  (ref) => TransactionsRepository(ref.watch(appDatabaseProvider)),
);
