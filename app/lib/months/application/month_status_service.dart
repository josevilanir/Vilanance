import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../database/database_provider.dart';
import '../../import_batches/application/import_batch_providers.dart';
import '../../import_batches/data/import_batches_repository.dart';

/// R12: se um mês já está completo, a partir das contas e dos lotes
/// confirmados. Usado pelo Início (status do mês) e pelo + Lançar (aviso de
/// R9.11).
class MonthStatusService {
  MonthStatusService(this._accounts, this._batches);

  final AccountsRepository _accounts;
  final ImportBatchesRepository _batches;

  /// [extraPeriods] simula lotes ainda não confirmados: a Etapa 5 mostra o
  /// status do mês depois da confirmação.
  Future<MonthCompleteness> completeness(
    YearMonth month, {
    required DateTime today,
    List<ConfirmedBatchPeriod> extraPeriods = const [],
  }) async {
    final covered = coverageByAccount([
      ...await _batches.confirmedPeriods(),
      ...extraPeriods,
    ]);
    final accounts = await _accounts.active();
    return monthCompleteness(
      month,
      today: today,
      accounts: [
        for (final a in accounts)
          CoverageAccount(
            id: a.id,
            createdAt: a.createdAt,
            coveredUntil: covered[a.id],
            importable: a.kind.isImportable,
            archived: a.archived,
          ),
      ],
    );
  }
}

final monthStatusServiceProvider = Provider(
  (ref) => MonthStatusService(
    ref.watch(accountsRepositoryProvider),
    ref.watch(importBatchesRepositoryProvider),
  ),
);

/// R12 de um mês. Relido quando o lote em staging muda: ao ser confirmado ele
/// sai do staging, e a cobertura pode ter avançado.
final monthCompletenessProvider = FutureProvider.autoDispose
    .family<MonthCompleteness, YearMonth>((ref, month) {
      ref.watch(stagingBatchProvider);
      return ref
          .watch(monthStatusServiceProvider)
          .completeness(month, today: ref.watch(clockProvider)());
    });
