import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:vilanance/database/app_database.dart';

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
        cleanDescription: 'Lançamento $id',
        amountCents: income ? cents : -cents,
        type: income ? TransactionType.income : TransactionType.purchase,
        categoryId: Value(categoryId),
        recordStatus: status,
        reconciliationStatus: Value(reconciliation),
        createdAt: date,
      ),
    );
