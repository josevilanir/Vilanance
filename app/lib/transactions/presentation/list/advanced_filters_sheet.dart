import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/tokens.dart';
import '../../application/transaction_filter.dart';
import '../../application/transactions_list_providers.dart';

const _origins = {
  null: 'Todas as origens',
  TransactionOrigin.manual: 'Lançados por mim',
  TransactionOrigin.imported: 'Do banco',
};

const _states = {
  null: 'Todas as situações',
  ReconciliationFilter.awaiting: 'Aguardando fatura',
  ReconciliationFilter.notFound: 'Não encontrado',
  ReconciliationFilter.notLaunched: 'Não lançado',
  ReconciliationFilter.reconciled: 'Conciliado',
};

const _transfers = {false: 'Mostrar tudo', true: 'Só transferências'};

Future<void> showAdvancedFilters(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const _AdvancedFilters(),
    );

class _AdvancedFilters extends ConsumerWidget {
  const _AdvancedFilters();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final set = ref.read(transactionFilterProvider.notifier);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._section(
                context,
                'Origem',
                _origins,
                filter.origin,
                set.setOrigin,
              ),
              ..._section(
                context,
                'Situação',
                _states,
                filter.reconciliation,
                set.setReconciliation,
              ),
              ..._section(
                context,
                'Transferências',
                _transfers,
                filter.transfersOnly,
                set.setTransfersOnly,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _section<T>(
    BuildContext context,
    String title,
    Map<T, String> options,
    T current,
    void Function(T) apply,
  ) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
    ),
    for (final MapEntry(key: value, value: label) in options.entries)
      ListTile(
        title: Text(label),
        selected: value == current,
        selectedColor: context.colors.primary,
        trailing: value == current ? const Icon(Icons.check_rounded) : null,
        onTap: () => apply(value),
      ),
  ];
}
