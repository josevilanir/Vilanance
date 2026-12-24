import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

/// R12.1: até que data cada conta importável já teve arquivo recebido.
typedef AccountCoverage = ({AccountRow account, DateTime? coveredUntil});

/// Recebimento: "Nubank Cartão: recebido até 25/10". Vem direto do banco
/// (lotes e contas), sem observar outro provider (ver `tasks/lessons.md`).
final accountCoverageProvider =
    StreamProvider.autoDispose<List<AccountCoverage>>((ref) async* {
      final batches = ref.watch(importBatchesRepositoryProvider);
      final accounts = ref.watch(accountsRepositoryProvider);
      Future<List<AccountCoverage>> read() async {
        final covered = coverageByAccount(await batches.confirmedPeriods());
        return [
          for (final a in await accounts.active())
            if (a.kind.isImportable) (account: a, coveredUntil: covered[a.id]),
        ];
      }

      yield await read();
      await for (final _ in batches.watchCoverageInputs()) {
        yield await read();
      }
    });
