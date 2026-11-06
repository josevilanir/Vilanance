import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/choice_sheet.dart';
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

/// T03: tipo, origem e estado de conciliação, atrás de um chip só. O rótulo
/// conta quantos estão ativos, para o filtro não ficar escondido.
class MoreFiltersChip extends ConsumerWidget {
  const MoreFiltersChip({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final filter = ref.read(transactionFilterProvider);
    final set = ref.read(transactionFilterProvider.notifier);

    Choice<Future<void> Function()?> entry<T>(
      String title,
      T? value,
      String all,
      Map<T, String> labels,
      void Function(T?) apply,
    ) {
      final active = labels[value];
      return (
        value: () async {
          if (!context.mounted) return;
          final picked = await showChoiceSheet<T?>(
            context,
            title: title,
            options: [
              (value: null, label: all, leading: null),
              for (final e in labels.entries)
                (value: e.key, label: e.value, leading: null),
            ],
            current: value,
          );
          if (picked != null) apply(picked.value);
        },
        label: active == null ? title : '$title: $active',
        leading: null,
      );
    }

    final next = await showChoiceSheet<Future<void> Function()?>(
      context,
      title: 'Mais filtros',
      options: [
        entry('Tipo', filter.kind, 'Todos os tipos', _kinds, set.setKind),
        entry(
          'Origem',
          filter.origin,
          'Todas as origens',
          _origins,
          set.setOrigin,
        ),
        entry(
          'Conciliação',
          filter.reconciliation,
          'Todas',
          _states,
          set.setReconciliation,
        ),
      ],
      current: null,
    );
    await next?.value?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final active = [
      filter.kind,
      filter.origin,
      filter.reconciliation,
    ].nonNulls.length;
    return FilterChip(
      label: Text(active == 0 ? 'Mais filtros' : 'Mais filtros ($active)'),
      showCheckmark: false,
      selected: active > 0,
      onSelected: (_) => _open(context, ref),
    );
  }
}
