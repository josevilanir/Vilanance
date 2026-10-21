import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';

import 'converters.dart';
import 'seed.dart';
import 'tables.dart';

export 'tables.dart' show BatchStatus;

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Statements,
    ImportBatches,
    InstallmentGroups,
    Transactions,
    MerchantRules,
    Budgets,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedDatabase(this);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(importBatches, importBatches.reconciledAt);
        await m.addColumn(transactions, transactions.pairDeclined);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
