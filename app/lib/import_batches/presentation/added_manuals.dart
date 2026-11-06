import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../transactions/application/manual_entry_service.dart';

/// R4.10: lançados dentro do recebimento, em staging com o lote. Excluir aqui
/// apaga na hora; o resto segue o destino do lote.
class AddedManuals extends ConsumerWidget {
  const AddedManuals({required this.rows, super.key});

  final List<TransactionRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discreet = ref.watch(discreetModeProvider);
    final accounts = {
      for (final a in ref.watch(accountsProvider).value ?? <AccountRow>[])
        a.id: a.name,
    };
    return Column(
      children: [
        for (final r in rows)
          ListTile(
            title: Text(r.cleanDescription),
            subtitle: Text(
              '${dayMonth(r.purchaseDate)} · ${accounts[r.accountId] ?? ''}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${r.amountCents > 0 ? '+' : ''}'
                  '${formatBrl(r.amountCents.abs(), discreet: discreet)}',
                ),
                IconButton(
                  tooltip: 'Excluir',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () =>
                      ref.read(manualEntryServiceProvider).undo({r.id}),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
