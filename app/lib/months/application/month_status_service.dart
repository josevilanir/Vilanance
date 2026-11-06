import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../database/database_provider.dart';
import '../../import_batches/data/import_batches_repository.dart';

/// R12: se um mês já está completo, a partir das contas e dos lotes
/// confirmados. Usado pelo Início (status do mês) e pelo + Lançar (aviso de
/// R9.11).
class MonthStatusService {
  MonthStatusService(this._accounts, this._batches);

  final AccountsRepository _accounts;
  final ImportBatchesRepository _batches;

  /// [extraPeriods] simula lotes ainda não confirmados: o resultado do recebimento mostra o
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

/// R12 de um mês, relido quando lotes ou contas mudam no banco.
///
/// Vem direto do banco, sem observar outro provider: o `homeDataProvider`
/// observa este, e um provider intermediário que dependesse de um provider
/// também visto pela tela da frente (o recebimento observa o lote em staging) seria
/// recalculado na volta da tela de trás, em pleno build — o Riverpod 3.3
/// acusa `markNeedsBuild` (ver `tasks/lessons.md`).
final monthCompletenessProvider = StreamProvider.autoDispose
    .family<MonthCompleteness, YearMonth>((ref, month) async* {
      final service = ref.watch(monthStatusServiceProvider);
      final batches = ref.watch(importBatchesRepositoryProvider);
      final today = ref.watch(clockProvider);
      yield await service.completeness(month, today: today());
      await for (final _ in batches.watchCoverageInputs()) {
        yield await service.completeness(month, today: today());
      }
    });
