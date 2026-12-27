import 'package:drift/drift.dart';

extension TableChanges on DatabaseConnectionUser {
  Stream<void> watchTables(Set<TableInfo<Table, dynamic>> tables) {
    final names = [for (final t in tables) t.actualTableName]..sort();
    return customSelect(
      "SELECT '${names.join(',')}'",
      readsFrom: tables,
    ).watch();
  }
}
