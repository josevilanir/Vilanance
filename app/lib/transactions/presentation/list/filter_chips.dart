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
    final allCategories =
        ref.watch(allCategoriesProvider).value ?? const <CategoryRow>[];

    Widget chip<K>(
      String placeholder,
      String plural,
      Set<K> selected,
      Map<K, String> names,
      List<Choice<({K id})?>> options,
      void Function(Set<K>) apply,
    ) {
      final label = switch (selected.length) {
        0 => placeholder,
        1 => names[selected.single] ?? placeholder,
        final n => '$n $plural',
      };
      return FilterChip(
        label: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxLabelWidth),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        showCheckmark: false,
        selected: selected.isNotEmpty,
        onSelected: (_) async {
          final picked = await showChoiceSheet<({K id})?>(
            context,
            title: placeholder,
            options: options,
            current: selected.length == 1 ? (id: selected.single) : null,
          );
          if (picked == null) return;
          final value = picked.value;
          apply(value == null ? <K>{} : {value.id});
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
          chip<String>(
            'Conta',
            'contas',
            filter.accountIds,
            {for (final a in accounts) a.id: a.name},
            [
              (value: null, label: 'Todas as contas', leading: null),
              for (final a in accounts)
                (value: (id: a.id), label: a.name, leading: null),
            ],
            set.setAccounts,
          ),
          chip<String?>(
            'Categoria',
            'categorias',
            filter.categoryIds,
            {
              null: 'Sem categoria',
              for (final x in allCategories) x.id: x.name,
            },
            [
              (value: null, label: 'Todas as categorias', leading: null),
              (value: (id: null), label: 'Sem categoria', leading: null),
              for (final x in categories)
                (
                  value: (id: x.id),
                  label: x.name,
                  leading: CategoryBadge(
                    icon: x.icon,
                    hue: x.colorHue,
                    size: 32,
                  ),
                ),
            ],
            set.setCategories,
          ),
          const MoreFiltersChip(),
        ],
      ),
    );
  }
}
