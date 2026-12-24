import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../transactions/application/transactions_service.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/import_batches_repository.dart';
import '../data/statements_repository.dart';

/// R4.5: uma linha que o arquivo trouxe e o app não entendeu.
typedef IgnoredLineView = ({int line, String raw, String reason});

/// T05: conta, período, leitura e conferência do total.
@immutable
class BatchReading {
  const BatchReading({
    required this.batch,
    required this.account,
    required this.readTotalCents,
    required this.printedTotalCents,
    required this.ignored,
  });

  final ImportBatchRow batch;
  final AccountRow? account;

  /// Soma do arquivo sem os pagamentos da fatura: positivo = a pagar.
  final int readTotalCents;

  /// Total impresso na fatura, digitado pela pessoa (o CSV não traz).
  final int? printedTotalCents;
  final List<IgnoredLineView> ignored;

  bool get isCard => account?.kind == AccountKind.creditCard;

  int? get totalDifferenceCents => isCard && printedTotalCents != null
      ? printedTotalCents! - readTotalCents
      : null;
}

class BatchReadingService {
  BatchReadingService({
    required ImportBatchesRepository batches,
    required TransactionsRepository transactions,
    required AccountsRepository accounts,
    required StatementsRepository statements,
    required InTransaction inTransaction,
    Uuid uuid = const Uuid(),
  }) : _batches = batches,
       _transactions = transactions,
       _accounts = accounts,
       _statements = statements,
       _inTransaction = inTransaction,
       _uuid = uuid;

  final ImportBatchesRepository _batches;
  final TransactionsRepository _transactions;
  final AccountsRepository _accounts;
  final StatementsRepository _statements;
  final InTransaction _inTransaction;
  final Uuid _uuid;

  Future<BatchReading> reading(String batchId) async {
    final batch = (await _batches.byId(batchId))!;
    final statementId = batch.statementId;
    final statement = statementId == null
        ? null
        : await _statements.byId(statementId);
    final total = statementReadTotalCents([
      for (final r in await _transactions.byBatch(batch.id))
        if (r.origin == TransactionOrigin.imported)
          (type: r.type, amountCents: r.amountCents),
    ]);
    return BatchReading(
      batch: batch,
      account: batch.accountId == null
          ? null
          : await _accounts.byId(batch.accountId!),
      readTotalCents: total,
      printedTotalCents: statement?.printedTotalCents,
      ignored: [
        for (final item in jsonDecode(batch.ignoredLines) as List<dynamic>)
          _ignored(item as Map<String, dynamic>),
      ],
    );
  }

  /// Conferência do total: grava o total impresso na fatura do lote
  /// (mês de referência e fechamento pelo fim do período).
  Future<void> setPrintedTotal(String batchId, int? cents) =>
      _inTransaction(() async {
        final batch = (await _batches.byId(batchId))!;
        final id = batch.statementId ?? _uuid.v4();
        await _statements.upsert(
          StatementsCompanion.insert(
            id: id,
            accountId: batch.accountId!,
            referenceMonth: YearMonth.of(batch.periodEnd!),
            closingDate: Value(batch.periodEnd),
            printedTotalCents: Value(cents),
          ),
        );
        await _batches.update(
          batch.id,
          ImportBatchesCompanion(statementId: Value(id)),
        );
      });
}

IgnoredLineView _ignored(Map<String, dynamic> j) => (
  line: j['line'] as int,
  raw: j['raw'] as String,
  reason: j['reason'] as String,
);

final batchReadingServiceProvider = Provider((ref) {
  final db = ref.watch(appDatabaseProvider);
  return BatchReadingService(
    batches: ref.watch(importBatchesRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    accounts: ref.watch(accountsRepositoryProvider),
    statements: ref.watch(statementsRepositoryProvider),
    inTransaction: db.transaction,
  );
});
