import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/database_provider.dart';
import '../../../theme/tokens.dart';
import '../../application/lancar_controller.dart';
import 'budget_preview_card.dart';
import 'category_grid.dart';
import 'complete_month_notice.dart';
import 'context_pills.dart';
import 'details_sheet.dart';
import 'owner_field.dart';

class LancarMiddle extends ConsumerWidget {
  const LancarMiddle({required this.args, required this.options, super.key});

  final LancarArgs args;
  final LancarOptions options;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = lancarControllerProvider(args);
    final form = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final now = ref.watch(clockProvider)();
    final category = options.all
        .where((c) => c.id == form.categoryId)
        .firstOrNull;

    return SingleChildScrollView(
      key: const Key('lancar-middle'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CompleteMonthNotice(date: form.date),
            if (form.errors.contains(ManualEntryError.futureDate))
              Semantics(
                liveRegion: true,
                child: Text(
                  'Data no futuro não é permitida',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall!.copyWith(color: context.colors.danger),
                ),
              ),
            CategoryGrid(
              primary: form.income ? options.income : options.tracked,
              others: form.income ? const [] : options.others,
              selectedId: form.categoryId,
              onSelected: controller.setCategory,
              errorText: form.errors.contains(ManualEntryError.categoryMissing)
                  ? 'Escolha a categoria'
                  : null,
            ),
            if (category != null && !form.income)
              BudgetPreviewCard(
                categoryId: category.id,
                categoryName: category.name,
                date: form.date,
                cents: form.budgetImpactCents,
              ),
            const SizedBox(height: 8),
            ContextPills(
              accounts: options.accounts,
              accountId: form.accountId ?? options.defaultAccountId,
              onAccount: controller.setAccount,
              date: form.date,
              today: DateTime.utc(now.year, now.month, now.day),
              onDate: controller.setDate,
              owner: form.takesOwner ? OwnerPill(args: args) : null,
              detailsFilled: form.hasDetails,
              onDetails: () => showDetailsSheet(context, args),
            ),
          ],
        ),
      ),
    );
  }
}
