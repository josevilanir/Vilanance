import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/components.dart';
import '../../transactions/presentation/lancar/lancar_sheet.dart';
import '../application/batch_confirmation_service.dart';
import '../application/review_filter.dart';
import '../application/staged_batch.dart';
import '../application/receipt_providers.dart';
import 'added_manuals.dart';
import 'confirm_parts.dart';
import 'not_found_section.dart';
import 'pair_tiles.dart';
import 'reading_details.dart';
import 'receipt_sections.dart';
import 'receipt_summary_card.dart';
import 'reconcile_texts.dart';
import 'review_tile.dart';

/// O resultado do recebimento numa tela: primeiro o que pede decisão, depois,
/// recolhido, o que já está certo. [card] diz se o arquivo é fatura ou extrato.
class ReceiptBody extends ConsumerWidget {
  const ReceiptBody({
    required this.batch,
    required this.staged,
    required this.summary,
    required this.card,
    super.key,
  });

  final ImportBatchRow batch;
  final StagedBatch staged;
  final ConfirmationSummary summary;
  final bool card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final known = ref.watch(knownMerchantsProvider).value ?? const <String>{};
    final rows = reviewRows(staged);
    final attention = [
      for (final r in rows)
        if (needsAttention(r)) r,
    ];
    final calm = [
      for (final r in rows)
        if (!needsAttention(r)) r,
    ];
    ReviewTile tile(TransactionRow r) => ReviewTile(
      key: ValueKey(r.id),
      row: r,
      isNew: !known.contains(normalizeDescription(r.cleanDescription)),
    );
    final automatic = staged.automatic.toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        ReceiptSummaryCard(
          entryCount: summary.newCount + summary.mergedCount,
          mergedCount: summary.mergedCount,
          spentCents: summary.fileSpentCents,
        ),
        ..._budgets(
          ref,
          'Impacto nos tetos',
          summary.budgets.where((b) => b.preview.changesBand),
        ),
        if (staged.awaitingNext.isNotEmpty)
          MutedLine(
            awaitingNextText(
              staged.awaitingNext.length,
              staged.period.end,
              card: card,
            ),
          ),
        if (staged.pairs.isEmpty && staged.notFound.isEmpty)
          const MutedLine('Nenhum lançamento seu para conferir neste período.'),
        if (staged.suggested.isNotEmpty) ...[
          const SectionHeader('Precisam de confirmação'),
          for (final p in staged.suggested) SuggestedPairCard(pair: p),
        ],
        if (staged.notFound.isNotEmpty) ...[
          SectionHeader(
            card ? 'Não encontrados na fatura' : 'Não encontrados no extrato',
          ),
          for (final m in staged.notFound)
            NotFoundTile(key: ValueKey(m.id), manual: m),
        ],
        if (attention.isNotEmpty) ...[
          const SectionHeader('Novos para conferir'),
          for (final r in attention) tile(r),
        ],
        if (calm.isNotEmpty)
          CollapsedGroup(
            title: 'Novos sem pendência · ${calm.length}',
            children: [for (final r in calm) tile(r)],
          ),
        if (automatic.isNotEmpty)
          CollapsedGroup(
            title: 'Unidos automaticamente · ${automatic.length}',
            children: [for (final p in automatic) AutomaticPairTile(pair: p)],
          ),
        if (staged.notLaunched.isNotEmpty)
          CollapsedGroup(
            title: 'Não lançados · ${staged.notLaunched.length}',
            children: _notLaunched(ref),
          ),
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
        ..._summary(ref),
      ],
    );
  }

  /// R11.9: os gastos que só vieram no arquivo, agrupados por categoria.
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

  List<Widget> _budgets(
    WidgetRef ref,
    String title,
    Iterable<BudgetImpact> impacts,
  ) {
    if (impacts.isEmpty) return const [];
    final discreet = ref.watch(discreetModeProvider);
    final names = {
      for (final c in ref.watch(allCategoriesProvider).value ?? <CategoryRow>[])
        c.id: c.name,
    };
    return [
      SectionHeader(title),
      for (final b in impacts)
        BudgetImpactTile(
          impact: b,
          category: names[b.categoryId] ?? '',
          discreet: discreet,
        ),
    ];
  }

  /// O que confirmar vai fazer: ajustes, descartes, regras novas, impacto nos
  /// tetos (R10.8) e o status do mês depois (R12).
  List<Widget> _summary(WidgetRef ref) {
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
    final accounts = {
      for (final a in ref.watch(allAccountsProvider).value ?? <AccountRow>[])
        a.id: a,
    };
    return [
      if (lines.isNotEmpty) ...[const SectionHeader('Ao confirmar'), ...lines],
      ..._budgets(
        ref,
        'Outros tetos',
        summary.budgets.where((b) => !b.preview.changesBand),
      ),
      const SectionHeader('Depois de confirmar'),
      for (final MapEntry(:key, :value) in summary.months.entries)
        SummaryLine(monthAfterText(key, value, accounts)),
    ];
  }
}
