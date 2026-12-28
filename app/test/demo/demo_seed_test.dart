import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/data/import_batches_repository.dart';
import 'package:vilanance/months/application/month_status_service.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../../tool/demo/demo_seed.dart';
import '../support/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  Future<MonthSummary> summaryOf(YearMonth month) async =>
      summarizeMonth(month, await TransactionsRepository(db).ledgerFor(month));

  Future<List<BudgetBand>> bandsOf(YearMonth month) async {
    final budgets = await BudgetsRepository(db).all();
    final summary = await summaryOf(month);
    return [
      for (final categoryId in {for (final b in budgets) b.categoryId})
        evaluateBudget(
          activeBudget(categoryId, month, budgets)!,
          spentCents: summary.spentIn(categoryId),
          monthIncomeCents: summary.incomeCents,
        ).band,
    ];
  }

  for (final today in [DateTime(2026, 12, 28), DateTime(2026, 12)]) {
    group('hoje no dia ${today.day}', () {
      final months = [for (var m = 10; m <= 12; m++) YearMonth(2026, m)];

      setUp(() => seedDemoData(db, today: today));

      test('cria as quatro contas e abre sem biometria', () async {
        final accounts = await AccountsRepository(db).active();
        final settings = await SettingsRepository(db).get();

        expect(
          accounts.map((a) => a.name),
          containsAll([
            'Nubank Cartão',
            'Nubank Conta',
            'BB Corrente',
            'Carteira',
          ]),
        );
        expect(settings.onboardingDone, isTrue);
        expect(settings.biometricsEnabled, isFalse);
        expect(settings.investmentGoalCents, isNotNull);
      });

      test('povoa três meses com gasto e entrada plausíveis', () async {
        for (final month in months) {
          final summary = await summaryOf(month);

          final isCurrent = month == months.last;
          final minSpent = isCurrent ? 50000 : 300000;
          expect(summary.spentCents, inInclusiveRange(minSpent, 600000));
          expect(summary.incomeCents, inInclusiveRange(580000, 800000));
          expect(summary.investedOutCents, 60000);
        }
        expect((await summaryOf(months[1])).investedInCents, 20000);
      });

      test('pagamento de fatura não entra no gasto', () async {
        final rows = await db.select(db.transactions).get();
        final bills = rows.where((r) => r.type == TransactionType.billPayment);

        expect(bills, hasLength(4));
        expect(bills.map((r) => sideOf(toLedgerEntry(r))).toSet(), {
          LedgerSide.excluded,
        });
      });

      test('R11 os meses fechados têm par conciliado e nada perdido', () async {
        final rows = await db.select(db.transactions).get();
        for (final month in months.take(2)) {
          final status = await MonthStatusService(
            AccountsRepository(db),
            ImportBatchesRepository(db),
          ).completeness(month, today: today);
          final reconciled = rows.where(
            (r) =>
                r.competence == month &&
                r.reconciliationStatus == ReconciliationStatus.reconciled,
          );

          expect(status.status, MonthStatus.complete);
          expect(reconciled.length, greaterThanOrEqualTo(4));
        }
        expect(
          rows.where(
            (r) => r.reconciliationStatus == ReconciliationStatus.notFound,
          ),
          isEmpty,
        );
      });

      test('R8.2 a parcela do 6x conta uma vez por mês', () async {
        final rows = await db.select(db.transactions).get();
        for (final month in months) {
          final counted = rows.where(
            (r) =>
                r.competence == month &&
                r.installmentTotal == 6 &&
                r.reconciliationStatus != ReconciliationStatus.reconciled,
          );

          expect(counted, hasLength(1));
        }
      });

      test('mostra teto folgado, perto do limite e estourado', () async {
        expect(
          await bandsOf(months.last),
          unorderedEquals([
            BudgetBand.within,
            BudgetBand.attention,
            BudgetBand.exceeded,
          ]),
        );
      });

      test('não deixa nada em staging nem no futuro', () async {
        final rows = await db.select(db.transactions).get();
        final batches = await db.select(db.importBatches).get();

        expect(
          rows.where((r) => r.recordStatus == RecordStatus.staging),
          isEmpty,
        );
        expect(batches, hasLength(6));
        expect(batches.map((b) => b.status).toSet(), {BatchStatus.confirmed});
        expect(
          rows.where(
            (r) => r.purchaseDate.isAfter(
              DateTime.utc(today.year, today.month, today.day),
            ),
          ),
          isEmpty,
        );
      });

      test('divide uma compra entre duas pessoas', () async {
        final people = await db.select(db.people).get();
        final shares = await db.select(db.transactionShares).get();

        expect(people, hasLength(2));
        expect(shares, hasLength(3));
      });

      test('a segunda execução não duplica', () async {
        final before = await db.select(db.transactions).get();

        await seedDemoData(db, today: today);

        expect(
          await db.select(db.transactions).get(),
          hasLength(before.length),
        );
      });

      test('com reset apaga e refaz do zero', () async {
        final before = await db.select(db.transactions).get();

        await seedDemoData(db, today: today, reset: true);
        final after = await db.select(db.transactions).get();

        expect(after, hasLength(before.length));
        expect(
          after.map((r) => r.id).toSet(),
          isNot(contains(before.first.id)),
        );
      });
    });
  }
}
