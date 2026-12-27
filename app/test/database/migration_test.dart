import 'package:drift_dev/api/migrations_native.dart';
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/seed.dart';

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

void _insertCategory(
  CommonDatabase raw,
  String id,
  String name, {
  CategoryNature nature = CategoryNature.expense,
  SystemCategory? systemKey,
}) => raw.execute(
  'INSERT INTO categories (id, name, icon, nature, tracked, system_key, '
  "archived, created_at) VALUES ('$id', '$name', 'label', '${nature.name}', "
  '0, ${_text(systemKey?.name)}, 0, $_utc)',
);

void _insertLedgerAtV3(CommonDatabase raw) {
  _insertLedgerAtV2(raw);
  raw.execute(
    'INSERT INTO accounts (id, name, institution, kind, is_system, archived, '
    "created_at) VALUES ('w', 'Carteira', 'none', 'wallet', 1, 0, $_utc)",
  );
  _insertCategory(raw, 'mercado', 'Feira', systemKey: SystemCategory.groceries);
  raw.execute(
    'INSERT INTO app_settings (id, onboarding_done, reference_income_cents) '
    'VALUES (1, 1, 500000)',
  );
  raw.execute(
    'INSERT INTO people (id, name, archived, created_at) '
    "VALUES ('p', 'Ana', 0, $_utc)",
  );
  raw.execute(
    'INSERT INTO transaction_shares (transaction_id, person_id, amount_cents) '
    "VALUES ('parcela1', 'p', -3000)",
  );
  raw.execute(
    "UPDATE transactions SET others_cents = -3000 WHERE id = 'parcela1'",
  );
}

const _goalColumn =
    'ALTER TABLE app_settings ADD COLUMN investment_goal_cents INTEGER NULL';

Future<List<String>> _stepThreeStatements(SchemaVerifier verifier) async {
  final v3 = await verifier.schemaAt(3);
  String sqlOf(String name) =>
      v3.rawDatabase.select('SELECT sql FROM sqlite_master WHERE name = ?', [
            name,
          ]).single['sql']
          as String;
  return [
    sqlOf('people'),
    sqlOf('transaction_shares'),
    'ALTER TABLE transactions ADD COLUMN others_cents INTEGER NOT NULL '
        'DEFAULT 0',
    'ALTER TABLE transactions ADD COLUMN shares_one_off INTEGER NOT NULL '
        'DEFAULT 0 CHECK (shares_one_off IN (0, 1))',
    sqlOf('share_person'),
  ];
}

Future<List<String>> _stepFiveStatements(SchemaVerifier verifier) async {
  final v5 = await verifier.schemaAt(5);
  String sqlOf(String name) =>
      v5.rawDatabase.select('SELECT sql FROM sqlite_master WHERE name = ?', [
            name,
          ]).single['sql']
          as String;
  return [sqlOf('notification_suggestions'), sqlOf('suggestion_fingerprint')];
}

void _insertLedgerAtV4(CommonDatabase raw) {
  _insertLedgerAtV3(raw);
  raw.execute('UPDATE app_settings SET investment_goal_cents = 20000');
}

Future<void> _expectLedgerFromV4(AppDatabase db) async {
  expect(await db.select(db.transactions).get(), hasLength(5));
  expect((await db.select(db.people).get()).single.name, 'Ana');
  final share = await db.select(db.transactionShares).getSingle();
  expect(share.amountCents, -3000);
  final settings = await db.select(db.appSettings).getSingle();
  expect(settings.investmentGoalCents, 20000);
  expect(await db.select(db.notificationSuggestions).get(), isEmpty);
}

Future<void> _expectInvestmentCategories(AppDatabase db) async {
  final categories = await db.select(db.categories).get();
  final byKey = {for (final c in categories) c.systemKey: c};
  expect(
    categories.map((c) => c.systemKey).nonNulls.toList()..sort(_byName),
    [...SystemCategory.values]..sort(_byName),
  );
  expect(byKey[SystemCategory.investment]!.id, investmentCategoryId);
  expect(
    byKey[SystemCategory.investmentWithdrawal]!.id,
    investmentWithdrawalCategoryId,
  );
}

int _byName(SystemCategory a, SystemCategory b) => a.name.compareTo(b.name);

Future<List<AccountRow>> _wallets(AppDatabase db) => (db.select(
  db.accounts,
)..where((a) => a.kind.equalsValue(AccountKind.wallet))).get();

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('R19.1 v2 → v5 guarda o que já existe e começa sem partes', () async {
    final schema = await verifier.schemaAt(2);
    _insertLedgerAtV2(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(db, 5);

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

  test('R19.11 v2 → v5 cria as tabelas prontas para gravar e apagar', () async {
    final schema = await verifier.schemaAt(2);
    _insertLedgerAtV2(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 5);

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

  test(
    'R19.1 R15.1 v1 → v5 passa pelas quatro migrações sem perder nada',
    () async {
      final schema = await verifier.schemaAt(1);
      _insertAccount(schema.rawDatabase);
      _insertTransaction(
        schema.rawDatabase,
        't',
        origin: 'imported',
        cents: -100,
      );
      final db = AppDatabase(schema.newConnection());

      await verifier.migrateAndValidate(db, 5);

      final account = await (db.select(
        db.accounts,
      )..where((a) => a.id.equals('a'))).getSingle();
      expect(account.name, 'Nubank');
      expect((await db.select(db.transactions).get()).single.amountCents, -100);
      expect(await db.select(db.people).get(), isEmpty);
      await _expectInvestmentCategories(db);
      expect(await _wallets(db), hasLength(1));
      final settings = await db.select(db.appSettings).getSingle();
      expect(settings.investmentGoalCents, isNull);
      await db.close();
    },
  );

  test('R15.1 v3 → v5 guarda tudo e cria as duas categorias', () async {
    final schema = await verifier.schemaAt(3);
    _insertLedgerAtV3(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(db, 5);

    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(5));
    expect(rows.singleWhere((r) => r.id == 'parcela1').othersCents, -3000);
    expect((await db.select(db.people).get()).single.name, 'Ana');
    final share = await db.select(db.transactionShares).getSingle();
    expect(share.amountCents, -3000);
    final settings = await db.select(db.appSettings).getSingle();
    expect(settings.onboardingDone, isTrue);
    expect(settings.referenceIncomeCents, 500000);
    expect(settings.investmentGoalCents, isNull);
    final feira = await (db.select(
      db.categories,
    )..where((c) => c.id.equals('mercado'))).getSingle();
    expect(feira.name, 'Feira');
    await _expectInvestmentCategories(db);
    expect((await _wallets(db)).single.id, 'w');
    await db.close();
  });

  test('R15.1 v3 com a coluna já criada termina a atualização', () async {
    final schema = await verifier.schemaAt(3);
    _insertLedgerAtV3(schema.rawDatabase);
    schema.rawDatabase.execute(_goalColumn);
    final db = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(db, 5);

    await _expectInvestmentCategories(db);
    expect(schema.rawDatabase.userVersion, 5);
    await db.close();
  });

  test(
    'R15.1 atualização interrompida no fim roda de novo sem duplicar',
    () async {
      final schema = await verifier.schemaAt(3);
      _insertLedgerAtV3(schema.rawDatabase);
      final first = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(first, 5);
      await first.close();
      schema.rawDatabase.userVersion = 3;

      final again = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(again, 5);
      await again.close();

      final db = AppDatabase(schema.newConnection());
      await _expectInvestmentCategories(db);
      expect(await _wallets(db), hasLength(1));
      expect(await db.select(db.appSettings).get(), hasLength(1));
      expect(await db.select(db.transactions).get(), hasLength(5));
      await db.close();
    },
  );

  for (var done = 1; done <= 5; done++) {
    test('R19.1 v2 → v5 retoma o passo 3 parado em $done de 5', () async {
      final statements = await _stepThreeStatements(verifier);
      final schema = await verifier.schemaAt(2);
      _insertLedgerAtV2(schema.rawDatabase);
      statements.take(done).forEach(schema.rawDatabase.execute);
      final db = AppDatabase(schema.newConnection());

      await verifier.migrateAndValidate(db, 5);

      expect(await db.select(db.transactions).get(), hasLength(5));
      await _expectInvestmentCategories(db);
      await db.close();
    });
  }

  const stepTwoStatements = [
    'ALTER TABLE import_batches ADD COLUMN reconciled_at TEXT NULL',
    'ALTER TABLE transactions ADD COLUMN pair_declined INTEGER NOT NULL '
        'DEFAULT 0 CHECK (pair_declined IN (0, 1))',
  ];
  for (var done = 1; done <= stepTwoStatements.length; done++) {
    test('R11.1 v1 → v5 retoma o passo 2 parado em $done de 2', () async {
      final schema = await verifier.schemaAt(1);
      _insertAccount(schema.rawDatabase);
      stepTwoStatements.take(done).forEach(schema.rawDatabase.execute);
      final db = AppDatabase(schema.newConnection());

      await verifier.migrateAndValidate(db, 5);

      await _expectInvestmentCategories(db);
      await db.close();
    });
  }

  test('R15.1 categoria da pessoa com o mesmo nome fica intacta', () async {
    final schema = await verifier.schemaAt(3);
    _insertCategory(schema.rawDatabase, 'minha', 'INVESTIMENTO');
    _insertCategory(
      schema.rawDatabase,
      'meu-resgate',
      'Resgate de investiménto',
      nature: CategoryNature.income,
    );
    final db = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(db, 5);

    final names = {
      for (final c in await db.select(db.categories).get()) c.id: c.name,
    };
    expect(names['minha'], 'INVESTIMENTO');
    expect(names['meu-resgate'], 'Resgate de investiménto');
    expect(names[investmentCategoryId], 'Investimento (app)');
    expect(
      names[investmentWithdrawalCategoryId],
      'Resgate de investimento (app)',
    );
    await db.close();
  });

  test('R15.1 nome igual em outra natureza não muda o do sistema', () async {
    final schema = await verifier.schemaAt(3);
    _insertCategory(
      schema.rawDatabase,
      'minha',
      'Investimento',
      nature: CategoryNature.income,
    );
    final db = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(db, 5);

    final system = await (db.select(
      db.categories,
    )..where((c) => c.id.equals(investmentCategoryId))).getSingle();
    expect(system.name, 'Investimento');
    await db.close();
  });

  test('R14.2 v4 → v5 guarda tudo e começa sem sugestões', () async {
    final schema = await verifier.schemaAt(4);
    _insertLedgerAtV4(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());

    await verifier.migrateAndValidate(db, 5);

    await _expectLedgerFromV4(db);
    expect(schema.rawDatabase.userVersion, 5);
    await db.close();
  });

  for (var done = 1; done <= 2; done++) {
    test('R14.4 v4 → v5 retoma o passo 5 parado em $done de 2', () async {
      final statements = await _stepFiveStatements(verifier);
      final schema = await verifier.schemaAt(4);
      _insertLedgerAtV4(schema.rawDatabase);
      statements.take(done).forEach(schema.rawDatabase.execute);
      final db = AppDatabase(schema.newConnection());

      await verifier.migrateAndValidate(db, 5);

      await _expectLedgerFromV4(db);
      expect(schema.rawDatabase.userVersion, 5);
      await db.close();
    });
  }
}
