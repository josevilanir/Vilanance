import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';

import '../../database/app_database.dart';
import '../../transactions/data/transactions_repository.dart';

/// Um par gravado no importado em staging (R11.2/R11.3), reconstruído com as
/// diferenças e o aviso de parcelamento.
@immutable
class StagedPair {
  const StagedPair(this.manual, this.imported, this.pair);

  final TransactionRow manual;
  final TransactionRow imported;
  final ReconciliationPair pair;

  /// "São gastos diferentes" / "Separar" ainda antes de confirmar.
  bool get declined => imported.pairDeclined;
}

/// O lote em staging como o resultado e a confirmação enxergam: tudo derivado
/// das linhas gravadas, para o recebimento reabrir exatamente onde parou (R4.8).
///
/// Um par só vale enquanto o manual continua aberto e confirmado na mesma
/// conta e ainda forma par com o importado: se o manual foi excluído ou
/// editado no meio do recebimento, o vínculo é ignorado e cada um segue sozinho.
@immutable
class StagedBatch {
  factory StagedBatch.read({
    required ImportBatchRow batch,
    required List<TransactionRow> rows,
    required Set<String> trackedCategoryIds,
  }) {
    final period = BatchPeriod(batch.periodStart!, batch.periodEnd!);
    final imported = <TransactionRow>[];
    final added = <TransactionRow>[];
    final openManuals = <String, TransactionRow>{};
    for (final r in rows) {
      if (r.batchId == batch.id) {
        (r.origin == TransactionOrigin.imported ? imported : added).add(r);
      } else if (_isOpenManual(r, batch.accountId)) {
        openManuals[r.id] = r;
      }
    }

    final pairs = <StagedPair>[];
    final linkedManuals = <String>{};
    for (final i in imported) {
      final manual = openManuals[i.reconciledWithId];
      if (!i.includedInBatch || manual == null) continue;
      if (!linkedManuals.add(manual.id)) continue;
      final manualEntry = toManualEntry(manual);
      final importedEntry = toImportedEntry(i);
      final pair = i.pairKind == PairKind.linked
          ? linkPair(manualEntry, importedEntry)
          : evaluatePair(manualEntry, importedEntry);
      if (pair == null) {
        linkedManuals.remove(manual.id);
        continue;
      }
      pairs.add(StagedPair(manual, i, pair));
    }
    return StagedBatch._(
      batch: batch,
      period: period,
      imported: imported,
      addedManuals: added,
      pairs: pairs,
      openManuals: openManuals.values.toList(),
      trackedCategoryIds: trackedCategoryIds,
    );
  }

  const StagedBatch._({
    required this.batch,
    required this.period,
    required this.imported,
    required this.addedManuals,
    required this.pairs,
    required List<TransactionRow> openManuals,
    required Set<String> trackedCategoryIds,
  }) : _openManuals = openManuals,
       _tracked = trackedCategoryIds;

  final ImportBatchRow batch;
  final BatchPeriod period;

  /// Importados do lote, incluídos ou não.
  final List<TransactionRow> imported;

  /// R4.10: "Esqueceu algo?", em staging junto com o lote.
  final List<TransactionRow> addedManuals;

  /// Pares válidos, aceitos ou recusados.
  final List<StagedPair> pairs;
  final List<TransactionRow> _openManuals;
  final Set<String> _tracked;

  Iterable<StagedPair> get accepted => pairs.where((p) => !p.declined);

  /// "Precisam de confirmação" (R11.3/R11.5).
  Iterable<StagedPair> get suggested =>
      pairs.where((p) => p.pair.kind == PairKind.suggested);

  /// "Unidos automaticamente" (R11.2).
  Iterable<StagedPair> get automatic =>
      pairs.where((p) => p.pair.kind == PairKind.automatic);

  Iterable<StagedPair> get linked =>
      pairs.where((p) => p.pair.kind == PairKind.linked);

  List<StagedPair> linkCandidatesFor(TransactionRow manual) {
    if (!notFoundOnConfirm.any((m) => m.id == manual.id)) return const [];
    final paired = {for (final p in accepted) p.imported.id};
    final byId = {
      for (final r in imported)
        if (r.includedInBatch &&
            r.duplicateFlag != DedupFlag.alreadyExists &&
            !paired.contains(r.id))
          r.id: r,
    };
    return [
      for (final pair in linkCandidates(
        toManualEntry(manual),
        byId.values.map(toImportedEntry),
      ))
        StagedPair(manual, byId[pair.imported.id]!, pair),
    ];
  }

  Iterable<TransactionRow> get included =>
      imported.where((r) => r.includedInBatch);

  /// Revisão e confirmação: desmarcados na revisão, apagados ao confirmar.
  Iterable<TransactionRow> get excluded =>
      imported.where((r) => !r.includedInBatch);

  /// Os "novos": importados que não vieram de par aceito (os "novos").
  Iterable<TransactionRow> get unpairedImported {
    final paired = {for (final p in accepted) p.imported.id};
    return imported.where((r) => !paired.contains(r.id));
  }

  /// "Não encontrados" (R11.8): dentro do período e sem par nenhum. O manual
  /// de um par recusado continua na seção do par, com o alternador.
  List<TransactionRow> get notFound =>
      _unlinked(ReconciliationStatus.notFound, pairs);

  /// R11.8 na confirmação: quem fica sem par aceito e cai dentro do período.
  List<TransactionRow> get notFoundOnConfirm =>
      _unlinked(ReconciliationStatus.notFound, accepted);

  /// "N lançamentos depois de DD/MM aguardam a próxima fatura".
  List<TransactionRow> get awaitingNext =>
      _unlinked(ReconciliationStatus.awaiting, accepted);

  /// "Não lançados" (R11.9): gasto de categoria acompanhada que veio só no
  /// arquivo.
  List<TransactionRow> get notLaunched {
    final linked = {for (final p in pairs) p.imported.id};
    return [
      for (final r in included)
        if (!linked.contains(r.id) &&
            isTrackedSpending(
              r.type,
              r.categoryId,
              _tracked,
              ownTransfer: r.ownTransfer,
            ))
          r,
    ];
  }

  List<TransactionRow> _unlinked(
    ReconciliationStatus outcome,
    Iterable<StagedPair> linkedBy,
  ) {
    final linked = {for (final p in linkedBy) p.manual.id};
    return [
      for (final m in _openManuals)
        if (!linked.contains(m.id) &&
            unpairedOutcome(toManualEntry(m), period) == outcome)
          m,
    ];
  }
}

bool _isOpenManual(TransactionRow r, String? accountId) =>
    r.accountId == accountId &&
    r.origin == TransactionOrigin.manual &&
    r.recordStatus == RecordStatus.confirmed &&
    (r.reconciliationStatus?.isOpen ?? false);
