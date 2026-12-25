import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/dates.dart';
import '../../../people/application/share_transfer.dart';
import '../../../settings/application/settings_providers.dart';
import '../../../theme/components.dart';
import '../../../theme/tokens.dart';
import '../../application/detail_providers.dart';
import '../../application/transaction_filter.dart';
import 'detail_actions.dart';
import 'detail_sections.dart';
import 'owner_row.dart';
import 'reconciliation_block.dart';

/// T04 Detalhe, empilhado sobre a barra.
class DetailScreen extends ConsumerWidget {
  const DetailScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(transactionDetailProvider(id));
    return switch (data) {
      AsyncValue(:final value?) => _Detail(value),
      AsyncData() || AsyncError() => Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Lançamento não encontrado.')),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _Detail extends ConsumerWidget {
  const _Detail(this.detail);

  final TransactionDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final row = detail.row;
    final actions = DetailActions(context, ref, detail);
    final discreet = ref.watch(discreetModeProvider);
    final kind = kindOf(row);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(row.cleanDescription, style: text.titleSmall),
            Text(
              weekdayDate(row.purchaseDate),
              style: text.labelMedium!.copyWith(color: c.textVariant),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Excluir',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: actions.delete,
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: 32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(switch (kind) {
                  KindFilter.expense => 'Gasto',
                  KindFilter.income => 'Entrada',
                  KindFilter.transfer => 'Transferência',
                }, style: text.bodyMedium!.copyWith(color: c.textVariant)),
                Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: MoneyDisplay(
                          cents: row.amountCents,
                          style: text.displayLarge!,
                          discreet: discreet,
                          color: kind == KindFilter.income ? c.positive : null,
                        ),
                      ),
                    ),
                    if (!detail.coreEditable) ...[
                      const SizedBox(width: 8),
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: c.textVariant,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (canHoldShares(row) &&
              row.reconciliationStatus != ReconciliationStatus.reconciled)
            OwnerRow(row: row),
          ReconciliationBlock(detail: detail, actions: actions),
          const SizedBox(height: 16),
          ...editableSection(detail, actions),
          ...readOnlySection(context, detail),
          SwitchListTile(
            title: const Text('Transferência entre contas'),
            subtitle: const Text('Não conta como gasto nem como entrada'),
            value: row.ownTransfer,
            onChanged: actions.setOwnTransfer,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              originLine(detail),
              style: text.bodySmall!.copyWith(color: c.textVariant),
            ),
          ),
        ],
      ),
    );
  }
}
