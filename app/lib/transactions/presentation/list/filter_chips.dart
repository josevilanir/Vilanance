import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../accounts/application/accounts_provider.dart';
import '../../../categories/application/categories_provider.dart';
import '../../../database/app_database.dart';
import '../../../database/database_provider.dart';
import '../../../l10n/dates.dart';
import '../../../theme/choice_sheet.dart';
import '../../../theme/components.dart';
import '../../application/transaction_filter.dart';
import '../../application/transactions_list_providers.dart';

const _kinds = {
  KindFilter.expense: 'Gastos',
  KindFilter.income: 'Entradas',
  KindFilter.transfer: 'Transferências',
};

const _origins = {
  TransactionOrigin.manual: 'Lançados por mim',
  TransactionOrigin.imported: 'Do banco',
};

const _states = {
  ReconciliationFilter.awaiting: 'Aguardando fatura',
  ReconciliationFilter.notFound: 'Não encontrado',
  ReconciliationFilter.notLaunched: 'Não lançado',
  ReconciliationFilter.reconciled: 'Conciliado',
};

/// T03: mês, conta, categoria, tipo, origem e estado de conciliação. Cada
/// chip abre uma lista; a primeira opção limpa o filtro.
class FilterChips extends ConsumerWidget {
  const FilterChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final set = ref.read(transactionFilterProvider.notifier);
    final accounts = ref.watch(accountsProvider).value ?? const <AccountRow>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <CategoryRow>[];
    final current = YearMonth.of(ref.watch(clockProvider)());
    final months = [for (var i = 0; i < 12; i++) current.addMonths(-i)];

    Widget chip<T>(
      String placeholder,
      T value,
      List<Choice<T>> options,
      void Function(T) apply, {
      bool alwaysSelected = false,
    }) {
      final label = options.where((o) => o.value == value).firstOrNull?.label;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FilterChip(
          label: Text(value == null ? placeholder : (label ?? placeholder)),
          selected: alwaysSelected || value != null,
          onSelected: (_) async {
            final picked = await showChoiceSheet<T>(
              context,
              title: placeholder,
              options: options,
              current: value,
            );
            if (picked != null) apply(picked.value);
          },
        ),
      );
    }

    List<Choice<T?>> withAll<T>(String all, Map<T, String> labels) => [
      (value: null, label: all, leading: null),
      for (final e in labels.entries)
        (value: e.key, label: e.value, leading: null),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          chip<YearMonth>(
            'Mês',
            filter.month,
            [
              for (final m in months)
                (value: m, label: monthTitle(m), leading: null),
            ],
            set.setMonth,
            alwaysSelected: true,
          ),
          chip<String?>('Conta', filter.accountId, [
            ...withAll<String>('Todas as contas', const {}),
            for (final a in accounts)
              (value: a.id, label: a.name, leading: null),
          ], set.setAccount),
          chip<String?>('Categoria', filter.categoryId, [
            ...withAll<String>('Todas as categorias', const {}),
            for (final x in categories)
              (
                value: x.id,
                label: x.name,
                leading: CategorySquare(hue: x.colorHue),
              ),
          ], set.setCategory),
          chip(
            'Tipo',
            filter.kind,
            withAll('Todos os tipos', _kinds),
            set.setKind,
          ),
          chip(
            'Origem',
            filter.origin,
            withAll('Todas as origens', _origins),
            set.setOrigin,
          ),
          chip(
            'Conciliação',
            filter.reconciliation,
            withAll('Todas', _states),
            set.setReconciliation,
          ),
        ],
      ),
    );
  }
}
