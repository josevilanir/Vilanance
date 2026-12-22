import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/application/categories_provider.dart';
import '../../../theme/choice_sheet.dart';
import '../../../theme/category_badge.dart';
import '../../../theme/tokens.dart';
import '../../application/transactions_list_providers.dart';
import '../../application/transactions_service.dart';

/// T03 em seleção múltipla: trocar categoria, marcar entre contas, excluir.
class SelectionAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const SelectionAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final ids = ref.watch(selectionProvider);
    final selection = ref.read(selectionProvider.notifier);
    final service = ref.read(transactionsServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    // Observado aqui: o Riverpod 3 pausa provider sem ouvinte, e um `read`
    // no toque veria a lista ainda carregando.
    final categories = ref.watch(categoriesProvider).value ?? const [];

    Future<void> changeCategory() async {
      final picked = await showChoiceSheet<String?>(
        context,
        title: 'Trocar categoria',
        current: null,
        options: [
          for (final x in categories)
            (
              value: x.id,
              label: x.name,
              leading: CategoryBadge(icon: x.icon, hue: x.colorHue, size: 32),
            ),
        ],
      );
      if (picked?.value == null) return;
      await service.changeCategory(ids, picked!.value!);
      selection.clear();
    }

    Future<void> markTransfer() async {
      await service.markOwnTransfer(ids);
      selection.clear();
      messenger.showSnackBar(
        const SnackBar(content: Text('Marcados como entre contas')),
      );
    }

    Future<void> delete() async {
      final n = ids.length;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            n == 1 ? 'Excluir 1 lançamento?' : 'Excluir $n lançamentos?',
          ),
          content: const Text(
            'Se algum veio do banco e tinha um lançamento seu unido a ele, o '
            'seu volta a contar.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Excluir'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await service.delete(ids);
      selection.clear();
    }

    return AppBar(
      toolbarHeight: 64,
      backgroundColor: c.surface1,
      leading: IconButton(
        tooltip: 'Cancelar seleção',
        icon: const Icon(Icons.close_rounded),
        onPressed: selection.clear,
      ),
      title: Text(
        ids.length == 1 ? '1 selecionado' : '${ids.length} selecionados',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      actions: [
        IconButton(
          tooltip: 'Trocar categoria',
          icon: const Icon(Icons.category_outlined),
          onPressed: changeCategory,
        ),
        IconButton(
          tooltip: 'Marcar como entre contas',
          icon: const Icon(Icons.swap_horiz_rounded),
          onPressed: markTransfer,
        ),
        IconButton(
          tooltip: 'Excluir',
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: delete,
        ),
      ],
    );
  }
}
