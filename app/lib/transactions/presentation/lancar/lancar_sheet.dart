import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/database_provider.dart';
import '../../application/lancar_controller.dart';
import '../../application/manual_entry_service.dart';
import 'account_picker.dart';
import 'amount_field.dart';
import 'budget_preview_card.dart';
import 'category_picker.dart';
import 'date_picker_row.dart';
import 'more_options.dart';

/// T06 "+ Lançar". [categoryId] vem preenchido quando aberto pelo "+" de uma
/// linha do bloco Acompanhados.
Future<void> showLancarSheet(BuildContext context, {String? categoryId}) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => LancarSheet(initialCategoryId: categoryId),
    );

const _errorText = {
  ManualEntryError.amountNotPositive: 'Informe o valor',
  ManualEntryError.categoryMissing: 'Escolha a categoria',
  ManualEntryError.futureDate: 'Data no futuro não é permitida',
};

class LancarSheet extends ConsumerWidget {
  const LancarSheet({required this.initialCategoryId, super.key});

  final String? initialCategoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final options = ref.watch(lancarOptionsProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: switch (options) {
          AsyncData(:final value) => _LancarBody(initialCategoryId, value),
          AsyncError() => const Center(
            child: Text('Não foi possível abrir o lançamento.'),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _LancarBody extends ConsumerWidget {
  const _LancarBody(this.initialCategoryId, this.options);

  final String? initialCategoryId;
  final LancarOptions options;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = lancarControllerProvider(initialCategoryId);
    final form = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final now = ref.watch(clockProvider)();
    final today = DateTime.utc(now.year, now.month, now.day);
    final accountId = form.accountId ?? options.defaultAccountId;
    final category = options.all
        .where((c) => c.id == form.categoryId)
        .firstOrNull;
    String? error(ManualEntryError e) =>
        form.errors.contains(e) ? _errorText[e] : null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Novo lançamento',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            key: ValueKey(form.generation),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              AmountField(
                cents: form.amountCents,
                onChanged: controller.setAmount,
                errorText: error(ManualEntryError.amountNotPositive),
              ),
              const SizedBox(height: 24),
              CategoryPicker(
                key: ValueKey(form.income),
                primary: form.income ? options.income : options.tracked,
                others: form.income ? const [] : options.others,
                selectedId: form.categoryId,
                onSelected: controller.setCategory,
                errorText: error(ManualEntryError.categoryMissing),
              ),
              if (category != null && !form.income)
                BudgetPreviewCard(
                  categoryId: category.id,
                  categoryName: category.name,
                  date: form.date,
                  cents: form.amountCents,
                ),
              const SizedBox(height: 24),
              AccountPicker(
                accounts: options.accounts,
                selectedId: accountId,
                onSelected: controller.setAccount,
              ),
              const SizedBox(height: 24),
              DatePickerRow(
                date: form.date,
                today: today,
                onChanged: controller.setDate,
              ),
              if (error(ManualEntryError.futureDate) case final message?)
                Text(message),
              const SizedBox(height: 16),
              MoreOptions(initialCategoryId: initialCategoryId),
            ],
          ),
        ),
        _Actions(initialCategoryId, options, categoryName: category?.name),
      ],
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions(this.initialCategoryId, this.options, {this.categoryName});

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
