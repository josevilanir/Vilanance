import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';
import 'staged_batch.dart';

/// Os lançamentos novos do recebimento: os que não vieram de par aceito
/// (os unidos já têm a categoria do manual), por data.
List<TransactionRow> reviewRows(StagedBatch staged) =>
    staged.unpairedImported.toList()
      ..sort((a, b) => a.purchaseDate.compareTo(b.purchaseDate));

/// Um novo "pede atenção" quando está sem categoria ou o arquivo o marcou
/// como possível duplicata / já existente (R5). O resto só entra, sem
/// exigir decisão.
bool needsAttention(TransactionRow r) =>
    r.categoryId == null || r.duplicateFlag != DedupFlag.none;
