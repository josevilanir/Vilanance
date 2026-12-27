import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/import_batches/application/batch_confirmation_service.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';

import '../support/fake_statement_files.dart';
import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late Map<SystemCategory, String> categories;
  late String card;

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 30, 12)),
      ],
    );
    categories = await CategoriesRepository(db).systemIds();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026),
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<String> received(List<String> lines) async {
    final batchId =
        (await container.read(receiveServiceProvider).start(cardCsv(lines))
                as ReceiveStarted)
            .batchId;
    await container
        .read(batchReconciliationServiceProvider)
        .ensureReconciled(batchId);
    return batchId;
  }

  Future<void> rewrite(String original, TransactionsCompanion changes) =>
      (db.update(
        db.transactions,
      )..where((t) => t.originalDescription.equals(original))).write(changes);

  Future<ConfirmationSummary> summary(String batchId) =>
      container.read(batchConfirmationServiceProvider).summary(batchId);

  test('R15.2 aporte fica fora do total de gastos do arquivo', () async {
    final batchId = await received([
      '2026-10-04,Cinemark,10.00',
      '2026-10-05,Aplicacao RDB,500.00',
    ]);
    await rewrite(
      'Aplicacao RDB',
      const TransactionsCompanion(categoryId: Value(investmentCategoryId)),
    );

    expect((await summary(batchId)).fileSpentCents, 1000);
  });

  test('R15.2 R10.8 resgate não muda o limite do teto percentual', () async {
    await container
        .read(manualEntryServiceProvider)
        .save(
          ManualEntryDraft(
            amountCents: 400000,
            categoryId: categories[SystemCategory.salary],
            accountId: card,
            date: DateTime.utc(2026, 10, 2),
            income: true,
          ),
        );
    final leisure = categories[SystemCategory.leisure]!;
    await BudgetsRepository(db).insert(
      Budget(
        id: 'b',
        categoryId: leisure,
        kind: BudgetKind.percentOfIncome,
        basisPoints: 1000,
        validFrom: YearMonth(2026, 10),
      ),
    );
    final batchId = await received([
      '2026-10-04,Cinemark,10.00',
      '2026-10-05,Resgate RDB,900.00',
    ]);
    await rewrite(
      'Cinemark',
      TransactionsCompanion(categoryId: Value(leisure)),
    );
    await rewrite(
      'Resgate RDB',
      const TransactionsCompanion(
        type: Value(TransactionType.income),
        amountCents: Value(90000),
        categoryId: Value(investmentWithdrawalCategoryId),
      ),
    );

    final impact = (await summary(batchId)).budgets.single;

    expect(impact.preview.before.limitCents, 40000);
    expect(impact.preview.after.limitCents, 40000);
  });
}
