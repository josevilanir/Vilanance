import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/data/categories_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../transactions/application/transactions_service.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/import_batches_repository.dart';
import 'staged_batch.dart';

/// Conciliação do recebimento (R11): roda uma vez e guarda as escolhas do
/// usuário. O par fica só no importado em staging; o manual só muda quando o
/// lote é confirmado.
class BatchReconciliationService {
  BatchReconciliationService({
    required ImportBatchesRepository batches,
    required TransactionsRepository transactions,
    required CategoriesRepository categories,
    required InTransaction inTransaction,
    required DateTime Function() clock,
  }) : _batches = batches,
       _transactions = transactions,
       _categories = categories,
       _inTransaction = inTransaction,
       _clock = clock;

  final ImportBatchesRepository _batches;
  final TransactionsRepository _transactions;
  final CategoriesRepository _categories;
  final InTransaction _inTransaction;
  final DateTime Function() _clock;

  /// R11.1: ao abrir o resultado do recebimento. Roda uma vez só por lote:
  /// sair e voltar não desfaz um "São gastos diferentes". Trocar a conta zera
  /// `reconciledAt` e a conciliação roda de novo.
  Future<void> ensureReconciled(String batchId) => _inTransaction(() async {
    final batch = await _requireStaging(batchId);
    if (batch.reconciledAt != null) return;
    final result = await _run(batch);
    final rows = await _transactions.byBatch(batch.id);
    await _transactions.updateMany(
      {
        for (final r in rows)
          if (r.origin == TransactionOrigin.imported) r.id,
      },
      const TransactionsCompanion(
        reconciledWithId: Value(null),
        pairKind: Value(null),
        pairDeclined: Value(false),
      ),
    );
    for (final pair in result.pairs) {
      await _transactions.update(
        pair.imported.id,
        TransactionsCompanion(
          reconciledWithId: Value(pair.manual.id),
          pairKind: Value(pair.kind),
        ),
      );
    }
    await _batches.update(
      batch.id,
      ImportBatchesCompanion(reconciledAt: Value(_clock())),
    );
  });

  /// "São gastos diferentes" / "Separar" (declined) e "Unir" (de volta).
  Future<void> setPairDeclined(String importedId, {required bool declined}) =>
      _transactions.update(
        importedId,
        TransactionsCompanion(pairDeclined: Value(declined)),
      );

  Future<void> link({
    required String batchId,
    required String importedId,
    required String manualId,
  }) => _inTransaction(() async {
    final batch = await _requireStaging(batchId);
    if (batch.reconciledAt == null) {
      throw StateError('Lote $batchId ainda não foi conciliado');
    }
    final staged = await read(batchId);
    final manual = await _transactions.byId(manualId);
    if (manual == null) {
      throw StateError('Lançamento $manualId não existe');
    }
    final candidate = staged
        .linkCandidatesFor(manual)
        .where((c) => c.imported.id == importedId);
    if (candidate.isEmpty) {
      throw StateError('Importado $importedId não pode ser vinculado');
    }
    for (final r in staged.imported) {
      if (r.id != importedId && r.reconciledWithId == manualId) {
        await _clearPair(r.id);
      }
    }
    await _transactions.update(
      importedId,
      TransactionsCompanion(
        reconciledWithId: Value(manualId),
        pairKind: const Value(PairKind.linked),
        pairDeclined: const Value(false),
      ),
    );
  });

  Future<void> unlink(String importedId) => _inTransaction(() async {
    final row = await _transactions.byId(importedId);
    final batchId = row?.batchId;
    if (row == null || batchId == null) {
      throw StateError('Importado $importedId não está num lote');
    }
    await _requireStaging(batchId);
    if (row.pairKind != PairKind.linked) {
      throw StateError('Importado $importedId não tem vínculo');
    }
    await _clearPair(importedId);
  });

  Future<void> _clearPair(String importedId) => _transactions.update(
    importedId,
    const TransactionsCompanion(
      reconciledWithId: Value(null),
      pairKind: Value(null),
      pairDeclined: Value(false),
    ),
  );

  /// Marcar ou desmarcar um importado. Desmarcado não entra no
  /// lote e é apagado ao confirmar (R5.3/R5.4: quem decide é o usuário).
  Future<void> setIncluded(String importedId, {required bool included}) =>
      _transactions.update(
        importedId,
        TransactionsCompanion(includedInBatch: Value(included)),
      );

  Future<StagedBatch> read(String batchId) async {
    final batch = await _requireStaging(batchId);
    return StagedBatch.read(
      batch: batch,
      rows: await _transactions.batchWithOpenManuals(
        batch.id,
        batch.accountId!,
      ),
      trackedCategoryIds: await _categories.trackedIds(),
    );
  }

  Stream<StagedBatch> watch(ImportBatchRow batch) async* {
    final tracked = await _categories.trackedIds();
    yield* _transactions
        .watchBatchWithOpenManuals(batch.id, batch.accountId!)
        .map(
          (rows) => StagedBatch.read(
            batch: batch,
            rows: rows,
            trackedCategoryIds: tracked,
          ),
        );
  }

  /// R11.1–R11.9 sobre os importados que entram no lote. "Já existe" (R5.3)
  /// fica de fora: é o mesmo lançamento de um lote anterior.
  Future<ReconciliationResult> _run(ImportBatchRow batch) async {
    final imported = [
      for (final r in await _transactions.byBatch(batch.id))
        if (r.origin == TransactionOrigin.imported &&
            r.includedInBatch &&
            r.duplicateFlag != DedupFlag.alreadyExists)
          toImportedEntry(r),
    ];
    return reconcile(
      imported: imported,
      manuals: await _transactions.openManuals(batch.accountId!),
      period: BatchPeriod(batch.periodStart!, batch.periodEnd!),
      trackedCategoryIds: await _categories.trackedIds(),
    );
  }

  Future<ImportBatchRow> _requireStaging(String batchId) async {
    final batch = await _batches.byId(batchId);
    if (batch == null || batch.status != BatchStatus.staging) {
      throw StateError('Lote $batchId não está em staging');
    }
    return batch;
  }
}

final batchReconciliationServiceProvider = Provider((ref) {
  final db = ref.watch(appDatabaseProvider);
  return BatchReconciliationService(
    batches: ref.watch(importBatchesRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    categories: ref.watch(categoriesRepositoryProvider),
    inTransaction: db.transaction,
    clock: ref.watch(clockProvider),
  );
});
