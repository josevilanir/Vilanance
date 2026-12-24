import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart';
import 'package:vilanance/database/app_database.dart';

import 'generated/schema.dart';

const _utc = "'2026-10-01T00:00:00.000Z'";

void _insertAccount(CommonDatabase raw) => raw.execute(
  'INSERT INTO accounts (id, name, institution, kind, is_system, archived, '
  "created_at) VALUES ('a', 'Nubank', 'nubank', 'creditCard', 0, 0, $_utc)",
);

void _insertTransaction(
  CommonDatabase raw,
  String id, {
  required String origin,
  required int cents,
  String? reconciliation,
  String? reconciledWith,
  String? group,
  int? number,
}) => raw.execute(
  'INSERT INTO transactions (id, account_id, origin, purchase_date, '
  'competence, clean_description, amount_cents, type, record_status, '
  'reconciliation_status, reconciled_with_id, installment_group_id, '
  'installment_number, installment_total, created_at) VALUES '
  "('$id', 'a', '$origin', $_utc, 202610, 'Loja $id', $cents, 'purchase', "
  "'confirmed', ${_text(reconciliation)}, ${_text(reconciledWith)}, "
  "${_text(group)}, ${number ?? 'NULL'}, ${number == null ? 'NULL' : 3}, $_utc)",
);

String _text(String? value) => value == null ? 'NULL' : "'$value'";

void _insertLedgerAtV2(CommonDatabase raw) {
  _insertAccount(raw);
  raw.execute(
    'INSERT INTO import_batches (id, account_id, file_name, file_hash, '
    "format, status, created_at) VALUES ('b', 'a', 'f.csv', 'h', "
    "'nubankCardCsv', 'confirmed', $_utc)",
  );
  raw.execute(
    'INSERT INTO installment_groups (id, account_id, clean_description, '
    'total_installments, installment_amount_cents, purchase_date) VALUES '
    "('g', 'a', 'Sofa', 3, 10000, $_utc)",
  );
  _insertTransaction(
    raw,
    'manual',
    origin: 'manual',
    cents: -5000,
    reconciliation: 'reconciled',
    reconciledWith: 'importado',
  );
  _insertTransaction(
    raw,
    'importado',
    origin: 'imported',
    cents: -5000,
    reconciledWith: 'manual',
  );
  for (var n = 1; n <= 3; n++) {
    _insertTransaction(
      raw,
      'parcela$n',
      origin: 'imported',
      cents: -10000,
      group: 'g',
      number: n,
    );
  }
}

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('R19.1 v2 → v3 guarda o que já existe e começa sem partes', () async {
    final schema = await verifier.schemaAt(2);
    _insertLedgerAtV2(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(db, 3);

    final rows = {
      for (final r in await db.select(db.transactions).get()) r.id: r,
    };
    expect(rows.keys, {
      'manual',
      'importado',
      'parcela1',
      'parcela2',
      'parcela3',
    });
    expect(rows.values.map((r) => r.othersCents), everyElement(0));
    expect(rows.values.map((r) => r.sharesOneOff), everyElement(isFalse));
    expect(rows['manual']!.reconciledWithId, 'importado');
    expect(rows['importado']!.reconciledWithId, 'manual');
    expect(rows['parcela2']!.installmentNumber, 2);
    expect(rows['parcela2']!.installmentGroupId, 'g');
    expect((await db.select(db.importBatches).get()).single.id, 'b');
    expect((await db.select(db.installmentGroups).get()).single.id, 'g');
    expect(await db.select(db.people).get(), isEmpty);
    expect(await db.select(db.transactionShares).get(), isEmpty);
    await db.close();
  });

  test('R19.11 v2 → v3 cria as tabelas prontas para gravar e apagar', () async {
    final schema = await verifier.schemaAt(2);
    _insertLedgerAtV2(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);

    await db.customStatement(
      'INSERT INTO people (id, name, archived, created_at) '
      "VALUES ('p', 'Ana', 0, $_utc)",
    );
    await db.customStatement(
      'INSERT INTO transaction_shares (transaction_id, person_id, '
      "amount_cents) VALUES ('parcela1', 'p', -3000)",
    );
    await db.customStatement("DELETE FROM transactions WHERE id = 'parcela1'");

    expect(await db.select(db.transactionShares).get(), isEmpty);
    expect(await db.select(db.people).get(), hasLength(1));
    await db.close();
  });

  test('R19.1 v1 → v3 passa pelas duas migrações sem perder a conta', () async {
    final schema = await verifier.schemaAt(1);
    _insertAccount(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(db, 3);

    expect((await db.select(db.accounts).get()).single.name, 'Nubank');
    expect(await db.select(db.people).get(), isEmpty);
    await db.close();
  });
}
