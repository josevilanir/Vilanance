import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/choice_sheet.dart';
import '../../theme/tokens.dart';
import '../../transactions/application/transactions_service.dart';
import '../application/import_batch_providers.dart';
import '../application/receipt_providers.dart';
import 'link_sheet.dart';

/// "Não encontrados" (R11.8): manual dentro do período sem par no arquivo.
class NotFoundTile extends ConsumerStatefulWidget {
  const NotFoundTile({required this.manual, super.key});

  final TransactionRow manual;

  @override
  ConsumerState<NotFoundTile> createState() => _NotFoundTileState();
}

class _NotFoundTileState extends ConsumerState<NotFoundTile> {
  TransactionsService get _service => ref.read(transactionsServiceProvider);

  @override
  Widget build(BuildContext context) {
    final m = widget.manual;
    final c = context.colors;
    final discreet = ref.watch(discreetModeProvider);
    final batchId = ref.watch(stagingBatchProvider).value?.id;
    final staged = batchId == null
        ? null
        : ref.watch(stagedBatchProvider(batchId)).value;
    final kept =
        batchId != null &&
        ref.watch(keptManualsProvider(batchId)).contains(m.id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(m.cleanDescription)),
              Text(formatBrl(m.amountCents.abs(), discreet: discreet)),
              const SizedBox(width: 8),
            ],
          ),
          Text(
            'Lançado por você em ${dayMonth(m.purchaseDate)}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: c.textVariant),
          ),
          if (kept)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Mantido: continua contando',
                    style: TextStyle(color: c.textVariant),
                  ),
                ),
                IconButton(
                  tooltip: 'Desfazer Manter',
                  icon: const Icon(Icons.undo_rounded),
                  onPressed: () => ref
                      .read(keptManualsProvider(batchId).notifier)
                      .undo(m.id),
                ),
              ],
            )
          else
            Wrap(
              children: [
                TextButton(
                  onPressed: batchId == null
                      ? null
                      : () => ref
                            .read(keptManualsProvider(batchId).notifier)
                            .keep(m.id),
                  child: const Text('Manter'),
                ),
                TextButton(
                  onPressed: staged == null
                      ? null
                      : () => showLinkSheet(
                          context,
                          batchId: batchId!,
                          manual: m,
                          candidates: staged.linkCandidatesFor(m),
                        ),
                  child: const Text('Vincular'),
                ),
                TextButton(
                  onPressed: _changeAccount,
                  child: const Text('Mudar conta'),
                ),
                TextButton(onPressed: _delete, child: const Text('Excluir')),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _changeAccount() async {
    final accounts = ref.read(accountsProvider).value ?? const <AccountRow>[];
    final picked = await showChoiceSheet<String>(
      context,
      title: 'Em qual conta foi?',
      current: widget.manual.accountId,
      options: [
        for (final a in accounts) (value: a.id, label: a.name, leading: null),
      ],
    );
    final id = picked?.value;
    if (id == null || id == widget.manual.accountId) return;
    await _service.editManual(widget.manual.id, accountId: id);
  }

  /// F05: compra cancelada.
  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir lançamento?'),
        content: const Text('Ele deixa de contar nos números do mês.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _service.delete({widget.manual.id});
  }
}

/// "Não lançados" (R11.9): informativo, agrupado por categoria.
class NotLaunchedGroup extends ConsumerWidget {
  const NotLaunchedGroup({required this.title, required this.rows, super.key});

  final String title;
  final List<TransactionRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discreet = ref.watch(discreetModeProvider);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium!.copyWith(color: c.textVariant),
          ),
        ),
        for (final r in rows)
          ListTile(
            dense: true,
            title: Text(r.cleanDescription),
            subtitle: Text(dayMonth(r.purchaseDate)),
            trailing: Text(formatBrl(r.amountCents.abs(), discreet: discreet)),
          ),
      ],
    );
  }
}
