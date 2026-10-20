import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

/// Lote em staging (R4.8), se houver: alimenta o badge da aba Receber e a
/// faixa "Continuar recebimento" do Início.
final stagingBatchProvider = StreamProvider<ImportBatchRow?>(
  (ref) => ref.watch(importBatchesRepositoryProvider).watchStaging(),
);
