import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../accounts/application/accounts_provider.dart';
import '../../../database/app_database.dart';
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
              _title(context, 'Contas'),
              _option(
                context,
                'Todas as contas',
                isSelected: filter.accountIds.isEmpty,
                onTap: () => set.setAccounts(const {}),
              ),
              for (final account in _accounts(ref, filter.accountIds))
                _option(
                  context,
                  account.name,
                  isSelected: filter.accountIds.contains(account.id),
                  onTap: () => set.toggleAccount(account.id),
                ),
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

  List<AccountRow> _accounts(WidgetRef ref, Set<String> selected) {
    final active = ref.watch(accountsProvider).value ?? const <AccountRow>[];
    final all = ref.watch(allAccountsProvider).value ?? const <AccountRow>[];
    final activeIds = {for (final a in active) a.id};
    return [
      for (final a in all)
        if (selected.contains(a.id) && !activeIds.contains(a.id)) a,
      ...active,
    ];
  }

  Widget _title(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    ),
  );

  Widget _option(
    BuildContext context,
    String label, {
    required bool isSelected,
    required VoidCallback onTap,
  }) => ListTile(
    title: Text(label),
    selected: isSelected,
    selectedColor: context.colors.primary,
    trailing: isSelected ? const Icon(Icons.check_rounded) : null,
    onTap: onTap,
  );

  List<Widget> _section<T>(
    BuildContext context,
    String title,
    Map<T, String> options,
    T current,
    void Function(T) apply,
  ) => [
    _title(context, title),
    for (final MapEntry(key: value, value: label) in options.entries)
      _option(
        context,
        label,
        isSelected: value == current,
        onTap: () => apply(value),
      ),
  ];
}
