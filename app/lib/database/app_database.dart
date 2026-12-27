import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:statement_parser/statement_parser.dart';

import 'converters.dart';
import 'seed.dart';
import 'tables.dart';

export 'tables.dart' show BatchStatus, SuggestionStatus;

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Statements,
    ImportBatches,
    InstallmentGroups,
    Transactions,
    People,
    TransactionShares,
    MerchantRules,
    Budgets,
    AppSettings,
    NotificationSuggestions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedDatabase(this);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await _addMissingColumn(m, importBatches, importBatches.reconciledAt);
        await _addMissingColumn(m, transactions, transactions.pairDeclined);
      }
      if (from < 3) {
        await m.createTable(people);
        await m.createTable(transactionShares);
        await _addMissingColumn(m, transactions, transactions.othersCents);
        await _addMissingColumn(m, transactions, transactions.sharesOneOff);
        await _createMissingIndex(m, sharePerson);
      }
      if (from < 4) {
        await _addMissingColumn(
          m,
          appSettings,
          appSettings.investmentGoalCents,
        );
      }
      if (from < 5) {
        await m.createTable(notificationSuggestions);
        await _createMissingIndex(m, suggestionFingerprint);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      if (details.hadUpgrade) await seedDatabase(this);
    },
  );

  Future<void> _addMissingColumn(
    Migrator m,
    TableInfo<Table, Object?> table,
    GeneratedColumn column,
  ) async {
    final existing = await customSelect(
      'SELECT 1 FROM pragma_table_info(?) WHERE name = ?',
      variables: [
        Variable.withString(table.actualTableName),
        Variable.withString(column.name),
      ],
    ).get();
    if (existing.isEmpty) await m.addColumn(table, column);
  }

  Future<void> _createMissingIndex(Migrator m, Index index) async {
    final existing = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'index' AND name = ?",
      variables: [Variable.withString(index.entityName)],
    ).get();
    if (existing.isEmpty) await m.createIndex(index);
  }
}
