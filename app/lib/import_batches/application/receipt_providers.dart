import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import 'batch_confirmation_service.dart';
import 'batch_reading_service.dart';
import 'batch_reconciliation_service.dart';
import 'staged_batch.dart';

/// Linhas do lote, relidas a cada mudança: a tela de resultado deriva delas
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

/// O lote como a conciliação e a confirmação enxergam, relido a cada mudança
/// nas linhas do lote ou nos manuais da conta.
final stagedBatchProvider = StreamProvider.autoDispose
    .family<StagedBatch, String>((ref, batchId) async* {
      final batch = await ref
          .watch(importBatchesRepositoryProvider)
          .byId(batchId);
      if (batch == null || batch.status != BatchStatus.staging) return;
      yield* ref.watch(batchReconciliationServiceProvider).watch(batch);
    });

/// Estabelecimentos já vistos em lançamentos confirmados (a etiqueta "Novo").
final knownMerchantsProvider = FutureProvider.autoDispose<Set<String>>(
  (ref) async => {
    for (final d
        in await ref
            .watch(transactionsRepositoryProvider)
            .confirmedDescriptions())
      normalizeDescription(d),
  },
);

/// O que confirmar faz (resumo, impacto nos tetos, status do mês depois).
/// Tudo na mesma tela, então recalcula a cada decisão do usuário: o resumo
/// acompanha o lote, nunca fica velho (R10.8).
final confirmationSummaryProvider = FutureProvider.autoDispose
    .family<ConfirmationSummary, String>((ref, batchId) {
      ref.watch(stagedBatchProvider(batchId));
      return ref.watch(batchConfirmationServiceProvider).summary(batchId);
    });

class KeptManuals extends Notifier<Set<String>> {
  KeptManuals(this.batchId);

  final String batchId;

  @override
  Set<String> build() => const {};

  void keep(String manualId) => state = {...state, manualId};

  void undo(String manualId) => state = {...state}..remove(manualId);
}

final keptManualsProvider =
    NotifierProvider.family<KeptManuals, Set<String>, String>(KeptManuals.new);

final statementsRevisionProvider = StreamProvider.autoDispose<int>((ref) {
  var revision = 0;
  return ref
      .watch(statementsRepositoryProvider)
      .watchStatementInputs()
      .map((_) => ++revision);
});

/// Leitura do arquivo: conta, linhas ignoradas e conferência de total.
final batchReadingProvider = FutureProvider.autoDispose
    .family<BatchReading, String>((ref, batchId) {
      ref
        ..watch(statementsRevisionProvider)
        ..watch(batchProvider(batchId))
        ..watch(batchRowsProvider(batchId));
      return ref.watch(batchReadingServiceProvider).reading(batchId);
    });
