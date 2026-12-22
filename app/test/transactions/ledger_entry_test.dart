import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 19, 12)),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test(
    'R1.3 parcela chega com a data da compra e a competência do mês dela',
    () async {
      final card = await AccountsRepository(db).create(
        name: 'Nubank Cartão',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        closingDay: 25,
        dueDay: 2,
        now: DateTime.utc(2026),
      );
      final categories = await CategoriesRepository(db).systemIds();
      await container
          .read(manualEntryServiceProvider)
          .save(
            ManualEntryDraft(
              amountCents: 9000,
              categoryId: categories[SystemCategory.leisure],
              accountId: card,
              date: DateTime(2026, 10, 19),
              installments: 3,
            ),
          );

      final entry = (await TransactionsRepository(
        db,
      ).ledgerFor(YearMonth(2026, 12))).single;

      expect(entry.purchaseDate, DateTime.utc(2026, 10, 19));
      expect(entry.competence, YearMonth(2026, 12));
    },
  );
}
