import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

/// Lançamento manual confirmado na carteira, para os testes de partes (R19).
/// [cents] positivo é saída; [income] inverte para entrada.
Future<void> insertManualEntry(
  AppDatabase db, {
  required String id,
  required String accountId,
  required int cents,
  required DateTime date,
  String? categoryId,
  bool income = false,
  String? description,
  TransactionType? type,
  RecordStatus status = RecordStatus.confirmed,
  ReconciliationStatus reconciliation = ReconciliationStatus.none,
}) => db
    .into(db.transactions)
    .insert(
      TransactionsCompanion.insert(
        id: id,
        accountId: accountId,
        origin: TransactionOrigin.manual,
        purchaseDate: date,
        competence: YearMonth.of(date),
        cleanDescription: description ?? 'Lançamento $id',
        amountCents: income ? cents : -cents,
        type:
            type ??
            (income ? TransactionType.income : TransactionType.purchase),
        categoryId: Value(categoryId),
        recordStatus: status,
        reconciliationStatus: Value(reconciliation),
        createdAt: date,
      ),
    );

/// As partes de uma transação, por pessoa (R19.1).
Future<Map<String, int>> sharesByPerson(AppDatabase db, String id) async => {
  for (final s in await (db.select(
    db.transactionShares,
  )..where((t) => t.transactionId.equals(id))).get())
    s.personId: s.amountCents,
};

/// Quanto cada pessoa deve (R19.3): só entra o que conta nos números.
Future<Map<String, int>> owedNow(AppDatabase db) async =>
    owedByPerson(await PeopleRepository(db).shareEntries());

/// O que o dono gastou no mês, só a parte dele (R19.2).
Future<int> ownerSpent(AppDatabase db, YearMonth month) async => summarizeMonth(
  month,
  await TransactionsRepository(db).ledgerFor(month),
).spentCents;
