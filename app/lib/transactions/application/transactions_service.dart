import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../import_batches/data/import_batches_repository.dart';
import '../data/transactions_repository.dart';

/// Roda [body] numa transação do banco: ou tudo, ou nada.
typedef InTransaction = Future<void> Function(Future<void> Function() body);

/// Edições de lançamentos confirmados (T03, T04). Toda regra de integridade
/// fica aqui, não na tela: R11 (nada conta duas vezes, manual nunca é
/// perdido).
class TransactionsService {
  TransactionsService({
    required TransactionsRepository transactions,
    required ImportBatchesRepository batches,
    required InTransaction inTransaction,
  }) : _transactions = transactions,
       _batches = batches,
       _inTransaction = inTransaction;

  final TransactionsRepository _transactions;
  final ImportBatchesRepository _batches;
  final InTransaction _inTransaction;

  /// T03 seleção múltipla: trocar a categoria.
  Future<void> changeCategory(Set<String> ids, String categoryId) =>
      _transactions.updateMany(
        ids,
        TransactionsCompanion(categoryId: Value(categoryId)),
      );

  /// T03 seleção múltipla: "Entre contas" (R2.2) sai das somas.
  Future<void> markOwnTransfer(Set<String> ids) => _transactions.updateMany(
    ids,
    const TransactionsCompanion(ownTransfer: Value(true)),
  );

  /// Exclui [ids]. Um importado que tinha absorvido um manual devolve o
  /// manual (R11.10): ele volta a contar e a esperar conciliação, nunca some
  /// junto (invariante 2).
  Future<void> delete(Set<String> ids) => _inTransaction(() async {
    final importedIds = <String>{};
    for (final id in ids) {
      final row = await _transactions.byId(id);
      if (row?.origin == TransactionOrigin.imported) importedIds.add(id);
    }
    if (importedIds.isNotEmpty) await _releaseManualsOf(importedIds);
    await _transactions.deleteWithEmptyGroups(ids);
  });

  /// R11.10: devolve os manuais absorvidos por [importedIds] ao estado que a
  /// data deles pede no período do lote do importado.
  Future<void> _releaseManualsOf(Set<String> importedIds) async {
    for (final manual in await _transactions.manualsAbsorbedBy(importedIds)) {
      final imported = await _transactions.byId(manual.reconciledWithId!);
      final batch = imported?.batchId == null
          ? null
          : await _batches.byId(imported!.batchId!);
      final start = batch?.periodStart;
      final end = batch?.periodEnd;
      final status = start == null || end == null
          ? ReconciliationStatus.awaiting
          : statusAfterUnpair(toManualEntry(manual), BatchPeriod(start, end));
      await _transactions.updateReconciliation(manual.id, status: status);
    }
  }
}

final transactionsServiceProvider = Provider((ref) {
  final db = ref.watch(appDatabaseProvider);
  return TransactionsService(
    transactions: ref.watch(transactionsRepositoryProvider),
    batches: ref.watch(importBatchesRepositoryProvider),
    inTransaction: db.transaction,
  );
});
