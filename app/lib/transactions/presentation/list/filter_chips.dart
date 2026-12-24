import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../accounts/application/accounts_provider.dart';
import '../../../categories/application/categories_provider.dart';
import '../../../database/app_database.dart';
import '../../../theme/choice_sheet.dart';
import '../../../theme/category_badge.dart';
import '../../application/transactions_list_providers.dart';
import 'more_filters_chip.dart';

/// Nome de conta ou categoria mais comprido que isto é cortado: com a largura
/// limitada, os chips ocupam no máximo duas linhas com a fonte padrão.
const _maxLabelWidth = 120.0;

class FilterChips extends ConsumerWidget {
  const FilterChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final set = ref.read(transactionFilterProvider.notifier);
    final accounts = ref.watch(accountsProvider).value ?? const <AccountRow>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <CategoryRow>[];

    Widget chip<T>(
      String placeholder,
      T value,
      List<Choice<T>> options,
      void Function(T) apply,
    ) {
      final label = options.where((o) => o.value == value).firstOrNull?.label;
      return FilterChip(
        label: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxLabelWidth),
          child: Text(
            value == null ? placeholder : (label ?? placeholder),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        showCheckmark: false,
        selected: value != null,
        onSelected: (_) async {
          final picked = await showChoiceSheet<T>(
            context,
            title: placeholder,
            options: options,
            current: value,
          );
          if (picked != null) apply(picked.value);
        },
      );
    }

    // Quebra a linha em vez de rolar: "Mais filtros" ficaria fora da tela.
    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        children: [
          chip<String?>('Conta', filter.accountId, [
            (value: null, label: 'Todas as contas', leading: null),
            for (final a in accounts)
              (value: a.id, label: a.name, leading: null),
          ], set.setAccount),
          chip<String?>('Categoria', filter.categoryId, [
            (value: null, label: 'Todas as categorias', leading: null),
            for (final x in categories)
              (
                value: x.id,
                label: x.name,
                leading: CategoryBadge(icon: x.icon, hue: x.colorHue, size: 32),
              ),
          ], set.setCategory),
          const MoreFiltersChip(),
        ],
      ),
    );
  }
}
