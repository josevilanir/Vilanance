import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../people/application/share_transfer.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/choice_sheet.dart';
import '../../theme/category_badge.dart';
import '../../theme/tokens.dart';
import '../../transactions/application/transactions_service.dart';
import '../../transactions/presentation/detail/apply_scope_dialog.dart';
import '../../transactions/presentation/investment_refusal.dart';
import '../application/batch_reconciliation_service.dart';
import 'review_owner_chip.dart';

const _chipsIndent = 48.0;

/// Novo do lote: checkbox, descrição limpa e original, chip de categoria e valor.
class ReviewTile extends ConsumerWidget {
  const ReviewTile({
    required this.row,
    required this.isNew,
    this.inheritedShares,
    super.key,
  });

  final TransactionRow row;

  /// "Novo": estabelecimento que nunca apareceu num lançamento confirmado.
  final bool isNew;

  final List<PersonShare>? inheritedShares;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final discreet = ref.watch(discreetModeProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final category = categories
        .where((x) => x.id == row.categoryId)
        .firstOrNull;
    final flag = switch (row.duplicateFlag) {
      DedupFlag.alreadyExists => 'Já existe',
      DedupFlag.possibleDuplicate => 'Possível duplicata',
      DedupFlag.none => isNew ? 'Novo' : null,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: row.includedInBatch,
                onChanged: (v) => ref
                    .read(batchReconciliationServiceProvider)
                    .setIncluded(row.id, included: v ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text(row.cleanDescription, style: text.bodyLarge),
                    Text(
                      '${dayMonth(row.purchaseDate)} · '
                      '${row.originalDescription ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall!.copyWith(color: c.textVariant),
                    ),
                  ],
                ),
              ),
              _Amount(row: row, flag: flag, discreet: discreet),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: _chipsIndent),
            child: Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: ReviewChipLabel(
                    leading: category == null
                        ? null
                        : CategoryBadge(
                            icon: category.icon,
                            hue: category.colorHue,
                            size: 24,
                          ),
                    text: category?.name ?? 'Sem categoria',
                  ),
                  labelPadding: EdgeInsets.zero,
                  padding: reviewChipPadding,
                  onPressed: () => _pickCategory(context, ref, category),
                ),
                if (canHoldShares(row))
                  ReviewOwnerChip(row: row, inherited: inheritedShares),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// R7.2 dentro do recebimento: "Este e os próximos" também aplica aos itens do
  /// lote com o mesmo estabelecimento.
  Future<void> _pickCategory(
    BuildContext context,
    WidgetRef ref,
    CategoryRow? current,
  ) async {
    final nature = categoryNatureOf(
      amountCents: row.amountCents,
      type: row.type,
    );
    final categories = [
      for (final c in ref.read(categoriesProvider).value ?? <CategoryRow>[])
        if (c.nature == nature) c,
    ];
    final picked = await showChoiceSheet<String>(
      context,
      title: 'Categoria',
      current: current?.id ?? '',
      options: [
        for (final c in categories)
          (
            value: c.id,
            label: c.name,
            leading: CategoryBadge(icon: c.icon, hue: c.colorHue, size: 32),
          ),
      ],
    );
    if (picked == null || picked.value == current?.id || !context.mounted) {
      return;
    }
    final service = ref.read(transactionsServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    final target = categories.firstWhere((c) => c.id == picked.value);
    final affected = await service.countSameMerchant(row.id);
    if (!context.mounted) return;
    final scope = await showApplyScopeDialog(
      context,
      merchant: row.cleanDescription,
      affected: affected,
      from: current,
      to: target,
    );
    if (scope == null) return;
    try {
      await service.recategorize(
        row.id,
        scope: scope,
        newCategoryId: picked.value,
      );
    } on SharedInvestmentException {
      showInvestmentRefusal(
        messenger,
        categoryName: target.name,
        isMany: scope != ApplyScope.onlyThis,
      );
    }
  }
}

class _Amount extends StatelessWidget {
  const _Amount({
    required this.row,
    required this.flag,
    required this.discreet,
  });

  final TransactionRow row;
  final String? flag;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final income = row.amountCents > 0;
    final flag = this.flag;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(height: 8),
        Text(
          '${income ? '+' : ''}'
          '${formatBrl(row.amountCents.abs(), discreet: discreet)}',
          style: text.bodyLarge!.copyWith(color: income ? c.positive : null),
        ),
        if (flag != null)
          Text(
            flag,
            style: text.labelSmall!.copyWith(
              color: row.duplicateFlag == DedupFlag.none
                  ? c.textVariant
                  : c.warning,
            ),
          ),
      ],
    );
  }
}
