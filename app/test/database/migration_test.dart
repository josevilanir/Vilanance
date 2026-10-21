import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';

import '../support/test_database.dart';
import 'generated/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    useHostSqlite();
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('v1 → v2 adiciona reconciledAt e pairDeclined sem perder dados', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute(
      'INSERT INTO accounts (id, name, institution, kind, is_system, archived, '
      "created_at) VALUES ('a', 'Nubank', 'nubank', 'creditCard', 0, 0, "
      "'2026-10-01T00:00:00.000Z')",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);
    final accounts = await db.select(db.accounts).get();
    expect(accounts.single.name, 'Nubank');
    await db.close();
  });
}
