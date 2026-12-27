import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/application/categories_provider.dart';
import '../../../theme/category_badge.dart';
import '../../../theme/choice_sheet.dart';
import '../../../theme/tokens.dart';
import '../../application/transactions_list_providers.dart';
import '../../application/transactions_service.dart';
import '../investment_refusal.dart';
import '../undo_snack_bar.dart';

/// T03 em seleção múltipla: trocar categoria, marcar entre contas, excluir.
class SelectionAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const SelectionAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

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
      final targetIds = Set<String>.of(ids);
      final nature = await service.sharedNature(targetIds);
      if (nature == null) {
        if (!messenger.mounted) return;
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(content: Text('Selecione só gastos ou só entradas')),
          );
        return;
      }
      if (!context.mounted) return;
      final picked = await showChoiceSheet<String?>(
        context,
        title: 'Trocar categoria',
        current: null,
        options: [
          for (final x in categories)
            if (x.nature == nature)
              (
                value: x.id,
                label: x.name,
                leading: CategoryBadge(icon: x.icon, hue: x.colorHue, size: 32),
              ),
        ],
      );
      final categoryId = picked?.value;
      if (categoryId == null) return;
      try {
        await service.changeCategory(targetIds, categoryId);
      } on SharedInvestmentException {
        showInvestmentRefusal(
          messenger,
          categoryName: categories.firstWhere((x) => x.id == categoryId).name,
          isMany: targetIds.length > 1,
        );
        return;
      }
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
      final targetIds = Set<String>.of(ids);
      final n = targetIds.length;
      if (n == 0) return;
      if (n == 1) {
        final deleted = await service.delete(targetIds);
        selection.clear();
        if (deleted.rows.isEmpty || !messenger.mounted) return;
        showUndoSnackBar(
          messenger,
          message: 'Lançamento excluído',
          actionLabel: 'Desfazer',
          action: () => service.restore(deleted),
        );
        return;
      }
      final confirmed = await _confirmBulkDelete(context, n);
      if (confirmed != true) return;
      await service.delete(targetIds);
      selection.clear();
    }

    return AppBar(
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

Future<bool?> _confirmBulkDelete(BuildContext context, int count) =>
    showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Excluir $count lançamentos?'),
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
