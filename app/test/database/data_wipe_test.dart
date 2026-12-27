import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/data_wipe.dart';
import 'package:vilanance/notification_suggestions/data/suggestions_repository.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  test(
    'R13.6, R19.11 apaga tudo e volta ao estado da primeira execução',
    () async {
      final now = DateTime.utc(2026, 10, 19);
      final card = await AccountsRepository(db).create(
        name: 'Nubank Cartão',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        now: now,
      );
      final cat = await CategoriesRepository(db).systemIds();
      await CategoriesRepository(
        db,
      ).setTracked(cat[SystemCategory.groceries]!, tracked: true);
      await BudgetsRepository(db).insert(
        Budget(
          id: 'b',
          categoryId: cat[SystemCategory.leisure]!,
          kind: BudgetKind.fixedAmount,
          amountCents: 45000,
          validFrom: YearMonth(2026, 10),
        ),
      );
      await db
          .into(db.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              id: 'lote',
              accountId: Value(card),
              fileName: 'f.csv',
              fileHash: 'h',
              format: 'nubankCardCsv',
              status: BatchStatus.confirmed,
              createdAt: now,
            ),
          );
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 't',
              accountId: card,
              batchId: const Value('lote'),
              origin: TransactionOrigin.imported,
              purchaseDate: now,
              competence: YearMonth.of(now),
              cleanDescription: 'Cinemark',
              amountCents: -3750,
              type: TransactionType.purchase,
              categoryId: Value(cat[SystemCategory.leisure]),
              recordStatus: RecordStatus.confirmed,
              createdAt: now,
            ),
          );
      final people = PeopleRepository(db);
      final ana = await people.create(name: 'Ana', now: now);
      await people.replaceShares('t', [PersonShare(ana, -1000)]);
      final suggestions = SuggestionsRepository(db);
      await suggestions.saveUnderstood(
        noticeKey: 'k',
        package: 'com.nu.production',
        fingerprint: 'fp',
        postedAt: now,
        amountCents: 3750,
        merchant: 'Cinemark',
        kind: BankNoticeKind.creditPurchase,
      );
      final suggestion = (await suggestions.pending()).single.id;
      await suggestions.chooseAccount(suggestion, card);
      await suggestions.chooseCategory(
        suggestion,
        cat[SystemCategory.leisure]!,
      );
      await SettingsRepository(db).update(
        const AppSettingsCompanion(
          onboardingDone: Value(true),
          biometricsEnabled: Value(true),
          referenceIncomeCents: Value(800000),
        ),
      );

      await wipeAllData(db);

      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.importBatches).get(), isEmpty);
      expect(await db.select(db.transactionShares).get(), isEmpty);
      expect(await db.select(db.people).get(), isEmpty);
      expect(await db.select(db.notificationSuggestions).get(), isEmpty);
      expect(await db.select(db.budgets).get(), isEmpty);
      final accounts = await AccountsRepository(db).active();
      expect(accounts.map((a) => a.kind), [AccountKind.wallet]);
      final categories = await CategoriesRepository(db).all();
      expect(categories, hasLength(SystemCategory.values.length));
      final tracked = await CategoriesRepository(db).trackedIds();
      expect(tracked, hasLength(3)); // R3.2 de novo
      final settings = await SettingsRepository(db).get();
      expect(settings.onboardingDone, isFalse);
      expect(settings.biometricsEnabled, isFalse);
      expect(settings.referenceIncomeCents, isNull);
    },
  );
}
