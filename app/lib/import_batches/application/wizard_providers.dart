import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import 'batch_confirmation_service.dart';
import 'batch_reading_service.dart';
import 'batch_reconciliation_service.dart';
import 'staged_batch.dart';

/// Linhas do lote, relidas a cada mudança: as telas do wizard derivam delas
/// (R4.8).
final batchRowsProvider = StreamProvider.autoDispose
    .family<List<TransactionRow>, String>(
      (ref, batchId) =>
          ref.watch(transactionsRepositoryProvider).watchByBatch(batchId),
    );

final batchProvider = StreamProvider.autoDispose
    .family<ImportBatchRow?, String>(
      (ref, batchId) =>
          ref.watch(importBatchesRepositoryProvider).watchById(batchId),
    );

/// Etapas 3 a 5: o lote como a conciliação e a confirmação enxergam,
/// relido a cada mudança nas linhas do lote ou nos manuais da conta.
final stagedBatchProvider = StreamProvider.autoDispose
    .family<StagedBatch, String>((ref, batchId) async* {
      final batch = await ref
          .watch(importBatchesRepositoryProvider)
          .byId(batchId);
      if (batch == null || batch.status != BatchStatus.staging) return;
      yield* ref.watch(batchReconciliationServiceProvider).watch(batch);
    });

/// Etapa 4: estabelecimentos já vistos em lançamentos confirmados.
final knownMerchantsProvider = FutureProvider.autoDispose<Set<String>>(
  (ref) async => {
    for (final d
        in await ref
            .watch(transactionsRepositoryProvider)
            .confirmedDescriptions())
      normalizeDescription(d),
  },
);

/// Etapa 5: lido uma vez ao entrar na etapa; nada muda enquanto ela está
/// aberta.
final confirmationSummaryProvider = FutureProvider.autoDispose
    .family<ConfirmationSummary, String>(
      (ref, batchId) =>
          ref.watch(batchConfirmationServiceProvider).summary(batchId),
    );

/// Etapa 2.
final batchReadingProvider = FutureProvider.autoDispose
    .family<BatchReading, String>((ref, batchId) {
      ref
        ..watch(batchProvider(batchId))
        ..watch(batchRowsProvider(batchId));
      return ref.watch(batchReadingServiceProvider).reading(batchId);
    });

/// Etapa 2: prévia da conciliação, sem gravar nada.
final reconciliationPreviewProvider = FutureProvider.autoDispose
    .family<ReconciliationPreview, String>((ref, batchId) {
      ref
        ..watch(batchProvider(batchId))
        ..watch(batchRowsProvider(batchId));
      return ref.watch(batchReconciliationServiceProvider).preview(batchId);
    });
