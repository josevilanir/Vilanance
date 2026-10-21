import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';
import 'staged_batch.dart';

/// Etapa 4 (T05): Sem categoria · Possível duplicata · Já existe ·
/// Estabelecimentos novos · Todos.
enum ReviewFilter {
  all('Todos'),
  uncategorized('Sem categoria'),
  possibleDuplicate('Possível duplicata'),
  alreadyExists('Já existe'),
  newMerchant('Novos');

  const ReviewFilter(this.label);

  final String label;
}

/// Os lançamentos novos da Etapa 4: os que não vieram de par aceito
/// (os unidos já têm a categoria do manual), por data.
List<TransactionRow> reviewRows(StagedBatch staged) =>
    staged.unpairedImported.toList()
      ..sort((a, b) => a.purchaseDate.compareTo(b.purchaseDate));

/// [known]: descrições limpas já confirmadas, normalizadas.
bool matchesReview(TransactionRow r, ReviewFilter filter, Set<String> known) =>
    switch (filter) {
      ReviewFilter.all => true,
      ReviewFilter.uncategorized => r.categoryId == null,
      ReviewFilter.possibleDuplicate =>
        r.duplicateFlag == DedupFlag.possibleDuplicate,
      ReviewFilter.alreadyExists => r.duplicateFlag == DedupFlag.alreadyExists,
      ReviewFilter.newMerchant => !known.contains(
        normalizeDescription(r.cleanDescription),
      ),
    };
