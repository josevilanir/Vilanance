import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/data_wipe.dart';
import 'package:vilanance/database/seed.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

import '../support/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  group('seed (§6)', () {
    test('cria as 25 categorias de sistema com a chave estável', () async {
      final categories = await db.select(db.categories).get();
      expect(categories, hasLength(SystemCategory.values.length));
      expect(
        categories.map((c) => c.systemKey).toSet(),
        SystemCategory.values.toSet(),
      );
    });

    test('R3.2 acompanha Restaurantes, Lazer e Compras por padrão', () async {
      final tracked = await (db.select(
        db.categories,
      )..where((c) => c.tracked.equals(true))).get();
      expect(tracked.map((c) => c.systemKey).toSet(), {
        SystemCategory.restaurants,
        SystemCategory.leisure,
        SystemCategory.shopping,
      });
    });

    test('cria a Carteira como conta de sistema não importável', () async {
      final wallet = await (db.select(
        db.accounts,
      )..where((a) => a.kind.equalsValue(AccountKind.wallet))).getSingle();
      expect(wallet.name, walletName);
      expect(wallet.isSystem, isTrue);
      expect(wallet.kind.isImportable, isFalse);
    });

    test(
      'cria a linha única de configurações com rebloqueio de 30 s',
      () async {
        final settings = await db.select(db.appSettings).getSingle();
        expect(settings.lockAfterSeconds, 30);
        expect(settings.onboardingDone, isFalse);
      },
    );

    test('R15.1 R13.6 as de investimento têm id fixa, também depois de '
        'apagar tudo', () async {
      Future<Map<SystemCategory?, String>> ids() async => {
        for (final c in await db.select(db.categories).get()) c.systemKey: c.id,
      };
      for (var round = 0; round < 2; round++) {
        final byKey = await ids();
        expect(byKey[SystemCategory.investment], investmentCategoryId);
        expect(
          byKey[SystemCategory.investmentWithdrawal],
          investmentWithdrawalCategoryId,
        );
        await wipeAllData(db);
      }
    });

    test('é idempotente', () async {
      await seedDatabase(db);
      await seedDatabase(db);
      expect(
        await db.select(db.categories).get(),
        hasLength(SystemCategory.values.length),
      );
      expect(await db.select(db.accounts).get(), hasLength(1));
      expect(await db.select(db.appSettings).get(), hasLength(1));
    });

    test('toda categoria de sistema tem aparência definida', () {
      expect(
        systemCategoryAppearance.keys.toSet(),
        SystemCategory.values.toSet(),
      );
    });
  });

  test('configurações recusam uma segunda linha', () async {
    expect(
      () => db
          .into(db.appSettings)
          .insert(AppSettingsCompanion.insert(id: const Value(2))),
      throwsA(isA<SqliteException>()),
    );
  });

  test('chaves estrangeiras estão ligadas', () async {
    final result = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(result.data.values.single, 1);
  });
}
