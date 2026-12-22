import 'package:finance_core/finance_core.dart';

/// Livro-razão em memória que aplica as regras como o service do app vai
/// aplicar: confirmar lote (R11.6), separar (R11.10) e desfazer (R11.11).
class TestLedger {
  final manuals = <String, ManualEntry>{};
  final manualStatus = <String, ReconciliationStatus>{};
  final manualCategory = <String, String?>{};
  final imported = <String, ImportedEntry>{};
  final importedCategory = <String, String?>{};
  final importedBatch = <String, String>{};
  final absorbedBy = <String, String>{}; // manualId → importedId
  final batchPeriods = <String, BatchPeriod>{};
  final deletedManuals = <String>{};

  void addManual(ManualEntry m) {
    manuals[m.id] = m;
    manualStatus[m.id] = m.status;
    manualCategory[m.id] = m.categoryId;
  }

  List<ManualEntry> get openManuals => [
    for (final m in manuals.values)
      if (!deletedManuals.contains(m.id))
        ManualEntry(
          id: m.id,
          accountId: m.accountId,
          date: m.date,
          amountCents: m.amountCents,
          status: manualStatus[m.id]!,
          createdAt: m.createdAt,
          cleanDescription: m.cleanDescription,
          categoryId: manualCategory[m.id],
          installment: m.installment,
          installmentGroupId: m.installmentGroupId,
        ),
  ];

  /// Etapa 3 → Etapa 5: concilia e confirma o lote, aceitando todos os pares.
  ReconciliationResult receive(
    String batchId,
    List<ImportedEntry> lines,
    BatchPeriod period, {
    Set<String> rejectPairsWithImported = const {},
  }) {
    final result = reconcile(
      imported: lines,
      manuals: openManuals,
      period: period,
      trackedCategoryIds: {'cat-lazer', 'cat-restaurantes', 'cat-compras'},
    );
    batchPeriods[batchId] = period;
    for (final line in lines) {
      imported[line.id] = line;
      importedCategory[line.id] = line.categoryId;
      importedBatch[line.id] = batchId;
    }
    for (final pair in result.pairs) {
      if (rejectPairsWithImported.contains(pair.imported.id)) continue;
      final merged = mergePair(pair);
      manualStatus[merged.manualId] = ReconciliationStatus.reconciled;
      absorbedBy[merged.manualId] = merged.importedId;
      importedCategory[merged.importedId] = merged.categoryId;
    }
    for (final m in result.notFound) {
      manualStatus[m.id] = ReconciliationStatus.notFound;
    }
    return result;
  }

  void unpair(String manualId) {
    final importedId = absorbedBy.remove(manualId)!;
    final period = batchPeriods[importedBatch[importedId]]!;
    manualStatus[manualId] = statusAfterUnpair(manuals[manualId]!, period);
  }

  void undoBatch(String batchId) {
    final ids = importedBatch.entries
        .where((e) => e.value == batchId)
        .map((e) => e.key)
        .toSet();
    for (final entry in absorbedBy.entries.toList()) {
      if (ids.contains(entry.value)) {
        manualStatus[entry.key] = ReconciliationStatus.awaiting;
        absorbedBy.remove(entry.key);
      }
    }
    for (final id in ids) {
      imported.remove(id);
      importedCategory.remove(id);
      importedBatch.remove(id);
    }
  }

  void deleteManual(String id) => deletedManuals.add(id);

  List<LedgerEntry> get entries => [
    for (final m in manuals.values)
      if (!deletedManuals.contains(m.id))
        LedgerEntry(
          id: m.id,
          accountId: m.accountId,
          competence: competenceOf(m.date, installment: m.installment),
          purchaseDate: m.date,
          amountCents: m.amountCents,
          type: TransactionType.purchase,
          origin: TransactionOrigin.manual,
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: manualStatus[m.id],
          categoryId: manualCategory[m.id],
        ),
    for (final i in imported.values)
      LedgerEntry(
        id: i.id,
        accountId: i.accountId,
        competence: competenceOf(i.date, installment: i.installment),
        purchaseDate: i.date,
        amountCents: i.amountCents,
        type: i.type,
        origin: TransactionOrigin.imported,
        recordStatus: RecordStatus.confirmed,
        categoryId: importedCategory[i.id],
      ),
  ];

  MonthSummary summary(YearMonth month) => summarizeMonth(month, entries);

  /// Invariante: gasto do mês = gasto do banco + manuais não conciliados.
  int bankPlusOpenManuals(YearMonth month) {
    var total = 0;
    for (final e in entries) {
      if (e.competence != month || sideOf(e) != LedgerSide.expense) continue;
      total -= e.amountCents;
    }
    return total;
  }
}
