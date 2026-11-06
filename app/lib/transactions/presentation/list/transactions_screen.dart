import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../accounts/application/accounts_provider.dart';
import '../../../categories/application/categories_provider.dart';
import '../../../database/app_database.dart';
import '../../../l10n/dates.dart';
import '../../../settings/application/settings_providers.dart';
import '../../../shell/routes.dart';
import '../../../theme/components.dart';
import '../../../theme/tokens.dart';
import '../../application/transaction_filter.dart';
import '../../application/transactions_list_providers.dart';
import 'filter_bar.dart';
import 'selection_app_bar.dart';
import 'transaction_tile.dart';

/// T03 Transações. [month] e, opcional, [categoryId] chegam pela rota quando a
/// pessoa toca numa categoria ou em "Ver todas" no Início. Sem FAB: lançar é o
/// botão central da barra.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key, this.categoryId, this.month});

  final String? categoryId;
  final YearMonth? month;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  @override
  void initState() {
    super.initState();
    _applyRoute();
  }

  @override
  void didUpdateWidget(TransactionsScreen old) {
    super.didUpdateWidget(old);
    if (old.categoryId != widget.categoryId || old.month != widget.month) {
      _applyRoute();
    }
  }

  void _applyRoute() {
    final category = widget.categoryId;
    final month = widget.month;
    if (month == null) return;
    // Mudar estado de provider durante o build é proibido: depois do quadro.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(selectionProvider.notifier).clear();
      ref
          .read(transactionFilterProvider.notifier)
          .showFromHome(month, categoryId: category);
      // Consome os parâmetros: o mesmo toque no Início precisa mudar a rota de
      // novo para reaplicar o filtro depois que a pessoa refinou aqui.
      context.go(Routes.transactions);
    });
  }

  @override
  Widget build(BuildContext context) {
    final selection = ref.watch(selectionProvider);
    final data = ref.watch(transactionGroupsProvider);
    final discreet = ref.watch(discreetModeProvider);
    final categories = {
      for (final x
          in ref.watch(allCategoriesProvider).value ?? const <CategoryRow>[])
        x.id: x,
    };
    final accounts = {
      for (final x
          in ref.watch(allAccountsProvider).value ?? const <AccountRow>[])
        x.id: x,
    };
    final selecting = selection.isNotEmpty;

    void open(String id) => selecting
        ? ref.read(selectionProvider.notifier).toggle(id)
        : context.push(Routes.transaction(id));

    return Scaffold(
      appBar: selecting
          ? const SelectionAppBar()
          : AppBar(title: const Text('Transações')),
      body: Column(
        children: [
          const FilterBar(),
          const SizedBox(height: 8),
          Expanded(
            child: switch (data) {
              AsyncValue(:final value?) when value.groups.isEmpty =>
                const _EmptyList(),
              AsyncValue(:final value?) => ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  for (final group in value.groups) ...[
                    Overline(
                      weekdayDate(group.day),
                      trailing: Text(
                        formatBrl(
                          group.totalCents,
                          signed: true,
                          discreet: discreet,
                        ),
                        style: TextStyle(
                          color: group.totalCents > 0
                              ? context.colors.positive
                              : context.colors.textVariant,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    for (final row in group.items)
                      TransactionTile(
                        key: ValueKey(row.id),
                        row: row,
                        category: categories[row.categoryId],
                        account: accounts[row.accountId],
                        state: reconciliationOf(row, value.paired),
                        discreet: discreet,
                        selected: selection.contains(row.id),
                        selectionMode: selecting,
                        onTap: () => open(row.id),
                        onLongPress: () =>
                            ref.read(selectionProvider.notifier).toggle(row.id),
                      ),
                  ],
                ],
              ),
              AsyncError() => const Center(
                child: Text('Não foi possível carregar os lançamentos.'),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Text(
      'Nenhum lançamento encontrado.',
      textAlign: TextAlign.center,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(color: context.colors.textVariant),
    ),
  );
}
