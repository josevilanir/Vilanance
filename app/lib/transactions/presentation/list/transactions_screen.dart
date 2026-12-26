import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../accounts/application/accounts_provider.dart';
import '../../../categories/application/categories_provider.dart';
import '../../../database/app_database.dart';
import '../../../l10n/dates.dart';
import '../../../months/application/selected_month_provider.dart';
import '../../../people/application/people_providers.dart';
import '../../../settings/application/settings_providers.dart';
import '../../../shell/routes.dart';
import '../../../theme/components.dart';
import '../../../theme/tokens.dart';
import '../../application/transaction_filter.dart';
import '../../application/transactions_list_providers.dart';
import 'empty_statement.dart';
import 'filter_bar.dart';
import 'selection_app_bar.dart';
import 'statement_app_bar.dart';
import 'transaction_tile.dart';
import 'transaction_tile_parts.dart';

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
          .show(month, categoryIds: {?category});
      // Consome os parâmetros: o mesmo toque no Início precisa mudar a rota de
      // novo para reaplicar o filtro depois que a pessoa refinou aqui.
      context.go(Routes.transactions);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(transactionGroupsProvider, (_, next) {
      final list = next.value;
      if (next.isLoading || next.hasError || list == null) return;
      ref.read(selectionProvider.notifier).keepOnly({
        for (final group in list.groups)
          for (final row in group.items) row.id,
      });
    });
    final selection = ref.watch(selectionProvider);
    final data = ref.watch(transactionGroupsProvider);
    final month = ref.watch(selectedMonthProvider);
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
    final shares = ref.watch(sharesByTransactionProvider);
    final people = ref.watch(allPeopleProvider);
    final selecting = selection.isNotEmpty;
    final isFiltered =
        ref.watch(transactionFilterProvider) != TransactionFilter();
    final isStacked = StatementAppBar.stacksIn(context);

    void open(String id) => selecting
        ? ref.read(selectionProvider.notifier).toggle(id)
        : context.push(Routes.transaction(id));

    return Scaffold(
      appBar: selecting
          ? const SelectionAppBar()
          : StatementAppBar(isStacked: isStacked),
      body: FilteredListLayout(
        header: isStacked ? const StatementMonth() : null,
        list: switch (data) {
          AsyncValue(hasError: true) => const Center(
            child: Text('Não foi possível carregar os lançamentos.'),
          ),
          AsyncValue(:final value?) when value.groups.isEmpty =>
            value.month == month
                ? EmptyStatement(isFiltered: isFiltered && !value.isMonthEmpty)
                : const SizedBox.shrink(),
          AsyncValue(:final value?) => ListView(
            key: ValueKey(value.month),
            padding: EdgeInsets.only(
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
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
                    state: value.stateOf(row),
                    sharedWith: sharedLabel(
                      row,
                      shares: shares,
                      people: people,
                    ),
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
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}
