import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import 'batch_reading_service.dart';
import 'batch_reconciliation_service.dart';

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
