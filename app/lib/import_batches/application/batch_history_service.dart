import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../transactions/application/transactions_service.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/import_batches_repository.dart';

/// T11: "87 lançamentos importados serão apagados; seus 12 lançamentos
/// manuais que tinham sido unidos voltarão a aguardar fatura".
@immutable
class UndoPreview {
  const UndoPreview({required this.importedCount, required this.restoredCount});

  final int importedCount;
  final int restoredCount;
}

/// T11: um lote com arquivo, conta, período, status e contagens.
@immutable
class BatchHistoryItem {
  const BatchHistoryItem({
    required this.batch,
    required this.accountName,
    required this.importedCount,
    required this.mergedCount,
  });

  final ImportBatchRow batch;
  final String? accountName;

  /// Importados que ficaram no lote (zero depois de descartar ou desfazer).
  final int importedCount;

  /// Unidos com um lançamento manual (R11.6).
  final int mergedCount;

  int get newCount => importedCount - mergedCount;
}

/// T11 Histórico de recebimentos: a lista e o "Desfazer recebimento" (R4.6).
class BatchHistoryService {
  BatchHistoryService({
    required ImportBatchesRepository batches,
    required TransactionsRepository transactions,
    required AccountsRepository accounts,
    required InTransaction inTransaction,
  }) : _batches = batches,
       _transactions = transactions,
       _accounts = accounts,
       _inTransaction = inTransaction;

  final ImportBatchesRepository _batches;
  final TransactionsRepository _transactions;
  final AccountsRepository _accounts;
  final InTransaction _inTransaction;

  /// Do mais recente para o mais antigo, relido a cada mudança.
  Stream<List<BatchHistoryItem>> watchHistory() async* {
    yield await history();
    await for (final _ in _batches.watchHistoryInputs()) {
      yield await history();
    }
  }

  Future<List<BatchHistoryItem>> history() async {
    final items = <BatchHistoryItem>[];
    for (final b in await _batches.history()) {
      final imported = [
        for (final r in await _transactions.byBatch(b.id))
          if (r.origin == TransactionOrigin.imported) r,
      ];
      final account = b.accountId == null
          ? null
          : await _accounts.byId(b.accountId!);
      items.add(
        BatchHistoryItem(
          batch: b,
          accountName: account?.name,
          importedCount: imported.length,
          mergedCount: imported.where((r) => r.reconciledWithId != null).length,
        ),
      );
    }
    return items;
  }

  Future<UndoPreview> undoPreview(String batchId) async {
    final batch = await _requireConfirmed(batchId);
    final imported = await _importedIds(batch.id);
    return UndoPreview(
      importedCount: imported.length,
      restoredCount: (await _transactions.manualsAbsorbedBy(imported)).length,
    );
  }

  /// R11.11 / F07: apaga o que o lote trouxe e devolve a `awaiting` todo
  /// manual que ele tinha absorvido. Nenhum lançamento manual confirmado é
  /// perdido; os lançados dentro do recebimento (R4.10) seguem o destino do lote.
  ///
  /// Os "Não encontrados" que este lote marcou também voltam a aguardar: o
  /// arquivo que dizia que eles não apareceram deixou de valer.
  Future<void> undo(String batchId) => _inTransaction(() async {
    final batch = await _requireConfirmed(batchId);
    final imported = await _importedIds(batch.id);
    for (final m in await _transactions.manualsAbsorbedBy(imported)) {
      await _transactions.updateReconciliation(
        m.id,
        status: ReconciliationStatus.awaiting,
      );
    }
    final period = BatchPeriod(batch.periodStart!, batch.periodEnd!);
    for (final m in await _transactions.openManuals(batch.accountId!)) {
      if (m.status == ReconciliationStatus.notFound &&
          period.contains(m.expectedDate)) {
        await _transactions.updateReconciliation(
          m.id,
          status: ReconciliationStatus.awaiting,
        );
      }
    }
    await _transactions.deleteWithEmptyGroups({
      for (final r in await _transactions.byBatch(batch.id)) r.id,
    });
    await _batches.update(
      batch.id,
      const ImportBatchesCompanion(status: Value(BatchStatus.undone)),
    );
  });

  Future<Set<String>> _importedIds(String batchId) async => {
    for (final r in await _transactions.byBatch(batchId))
      if (r.origin == TransactionOrigin.imported) r.id,
  };

  Future<ImportBatchRow> _requireConfirmed(String batchId) async {
    final batch = await _batches.byId(batchId);
    if (batch == null || batch.status != BatchStatus.confirmed) {
      throw StateError('Lote $batchId não está confirmado');
    }
    return batch;
  }
}

final batchHistoryServiceProvider = Provider((ref) {
  final db = ref.watch(appDatabaseProvider);
  return BatchHistoryService(
    batches: ref.watch(importBatchesRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    accounts: ref.watch(accountsRepositoryProvider),
    inTransaction: db.transaction,
  );
});

final batchHistoryProvider = StreamProvider.autoDispose<List<BatchHistoryItem>>(
  (ref) => ref.watch(batchHistoryServiceProvider).watchHistory(),
);
