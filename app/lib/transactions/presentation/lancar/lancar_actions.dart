import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/lancar_controller.dart';
import '../../application/manual_entry_service.dart';

/// Rodapé do T06: "Salvar" fecha e oferece "Desfazer"; "Salvar e lançar
/// outro" mantém a sheet aberta com conta, data e categoria.
class LancarActions extends ConsumerWidget {
  const LancarActions(
    this.initialCategoryId,
    this.options, {
    super.key,
    this.categoryName,
  });

  final String? initialCategoryId;
  final LancarOptions options;
  final String? categoryName;

  Future<void> _save(
    BuildContext context,
    WidgetRef ref, {
    required bool another,
  }) async {
    final controller = ref.read(
      lancarControllerProvider(initialCategoryId).notifier,
    );
    final cents = ref
        .read(lancarControllerProvider(initialCategoryId))
        .amountCents;
    final result = await controller.submit(options.defaultAccountId);
    if (result is! ManualEntrySaved || !context.mounted) return;

    final service = ref.read(manualEntryServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (another) {
      controller.resetForNext();
    } else {
      Navigator.pop(context);
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${categoryName ?? 'Lançamento'}: ${formatBrl(cents)} salvo',
        ),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () => service.undo(result.ids),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            key: const Key('lancar-save'),
            onPressed: () => _save(context, ref, another: false),
            child: const Text('Salvar'),
          ),
          TextButton(
            onPressed: () => _save(context, ref, another: true),
            child: const Text('Salvar e lançar outro'),
          ),
        ],
      ),
    ),
  );
}
