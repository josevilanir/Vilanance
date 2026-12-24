import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/lancar_sheet.dart';
import '../application/batch_confirmation_service.dart';
import '../application/staged_batch.dart';
import 'added_manuals.dart';
import 'confirm_parts.dart';
import 'not_found_section.dart';
import 'pair_tiles.dart';
import 'reading_details.dart';
import 'receipt_sections.dart';
import 'reconcile_texts.dart';

class ReceiptDetails extends StatelessWidget {
  const ReceiptDetails({
    required this.open,
    required this.onToggle,
    required this.batch,
    required this.staged,
    required this.summary,
    required this.calmTiles,
    super.key,
  });

  final bool open;
  final VoidCallback onToggle;
  final ImportBatchRow batch;
  final StagedBatch staged;
  final ConfirmationSummary summary;
  final List<Widget> calmTiles;

  @override
  Widget build(BuildContext context) {
    final count = batch.readCount;
    final label = open
        ? 'Ocultar detalhes'
        : count == 1
        ? 'Ver o lançamento'
        : 'Ver todos os $count lançamentos';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Icon(
                        open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: context.colors.textVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (open)
          _DetailsContent(
            batch: batch,
            staged: staged,
            summary: summary,
            calmTiles: calmTiles,
          ),
      ],
    );
  }
}

class _DetailsContent extends ConsumerWidget {
  const _DetailsContent({
    required this.batch,
    required this.staged,
    required this.summary,
    required this.calmTiles,
  });

  final ImportBatchRow batch;
  final StagedBatch staged;
  final ConfirmationSummary summary;
  final List<Widget> calmTiles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final automatic = staged.automatic.toList();
    final banded = summary.budgets.any((b) => b.preview.changesBand);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (calmTiles.isNotEmpty) ...[
          SectionHeader('Novos sem pendência · ${calmTiles.length}'),
          ...calmTiles,
        ],
        if (automatic.isNotEmpty) ...[
          SectionHeader('Unidos automaticamente · ${automatic.length}'),
          for (final p in automatic) AutomaticPairTile(pair: p),
        ],
        if (staged.notLaunched.isNotEmpty) ...[
          SectionHeader('Não lançados · ${staged.notLaunched.length}'),
          ..._notLaunched(ref),
        ],
        ReadingDetails(batch: batch),
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              onPressed: () => showLancarSheet(context, batchId: batch.id),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Esqueceu algo? Adicionar lançamento'),
            ),
          ),
        ),
        if (staged.addedManuals.isNotEmpty) ...[
          const SectionHeader('Adicionados agora'),
          AddedManuals(rows: staged.addedManuals),
        ],
        ..._confirmLines(ref),
        BudgetsSection(
          title: banded ? 'Outros tetos' : 'Impacto nos tetos',
          impacts: [
            for (final b in summary.budgets)
              if (!b.preview.changesBand) b,
          ],
        ),
        const SectionHeader('Depois de confirmar'),
        for (final MapEntry(:key, :value) in summary.months.entries)
          SummaryLine(monthAfterText(key, value, _accounts(ref))),
      ],
    );
  }

  Map<String, AccountRow> _accounts(WidgetRef ref) => {
    for (final a in ref.watch(allAccountsProvider).value ?? <AccountRow>[])
      a.id: a,
  };

  List<Widget> _notLaunched(WidgetRef ref) {
    final names = {
      for (final c in ref.watch(allCategoriesProvider).value ?? <CategoryRow>[])
        c.id: c.name,
    };
    final byCategory = <String?, List<TransactionRow>>{};
    for (final r in staged.notLaunched) {
      (byCategory[r.categoryId] ??= []).add(r);
    }
    return [
      for (final MapEntry(:key, :value) in byCategory.entries)
        NotLaunchedGroup(
          title: notLaunchedText(value.length, names[key] ?? 'categoria'),
          rows: value,
        ),
    ];
  }

  List<Widget> _confirmLines(WidgetRef ref) {
    final discreet = ref.watch(discreetModeProvider);
    final adjustments = summary.adjustments;
    final lines = [
      if (adjustments.count > 0)
        SummaryLine(
          '${adjustments.count} '
          '${adjustments.count == 1 ? 'ajuste' : 'ajustes'} de valor',
          detail:
              '${adjustments.totalCents >= 0 ? '+' : '−'} '
              '${formatBrl(adjustments.totalCents.abs(), discreet: discreet)}',
        ),
      if (summary.discardedCount > 0)
        SummaryLine(
          '${summary.discardedCount} '
          '${summary.discardedCount == 1 ? 'descartado' : 'descartados'}',
        ),
      if (summary.newRules.isNotEmpty)
        SummaryLine(
          '${summary.newRules.length} '
          '${summary.newRules.length == 1 ? 'regra nova' : 'regras novas'}',
        ),
      if (summary.uncategorizedCount > 0)
        SummaryLine(
          '${summary.uncategorizedCount} sem categoria vão para “Outros”',
        ),
    ];
    return [
      if (lines.isNotEmpty) ...[const SectionHeader('Ao confirmar'), ...lines],
    ];
  }
}
