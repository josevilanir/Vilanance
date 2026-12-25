import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../theme/components.dart';
import '../application/batch_confirmation_service.dart';
import '../application/receipt_providers.dart';
import '../application/review_filter.dart';
import '../application/staged_batch.dart';
import 'not_found_section.dart';
import 'pair_tiles.dart';
import 'reading_parts.dart';
import 'receipt_details.dart';
import 'receipt_sections.dart';
import 'receipt_summary_card.dart';
import 'reconcile_texts.dart';
import 'review_tile.dart';

class ReceiptBody extends ConsumerWidget {
  const ReceiptBody({
    required this.batch,
    required this.staged,
    required this.summary,
    required this.card,
    required this.detailsOpen,
    required this.onToggleDetails,
    super.key,
  });

  final ImportBatchRow batch;
  final StagedBatch staged;
  final ConfirmationSummary summary;
  final bool card;
  final bool detailsOpen;
  final VoidCallback onToggleDetails;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final known = ref.watch(knownMerchantsProvider).value ?? const <String>{};
    final rows = reviewRows(staged);
    ReviewTile tile(TransactionRow r) => ReviewTile(
      key: ValueKey(r.id),
      row: r,
      inheritedShares: summary.inheritedShares[r.id],
      isNew: !known.contains(normalizeDescription(r.cleanDescription)),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        ReceiptSummaryCard(
          entryCount: summary.newCount + summary.mergedCount,
          mergedCount: summary.mergedCount,
          spentCents: summary.fileSpentCents,
        ),
        BudgetsSection(
          title: 'Impacto nos tetos',
          impacts: [
            for (final b in summary.budgets)
              if (b.preview.changesBand) b,
          ],
        ),
        if (staged.awaitingNext.isNotEmpty)
          MutedLine(
            awaitingNextText(
              staged.awaitingNext.length,
              staged.period.end,
              card: card,
            ),
          ),
        if (staged.suggested.isNotEmpty) ...[
          const SectionHeader('Precisam de confirmação'),
          for (final p in staged.suggested) SuggestedPairCard(pair: p),
        ],
        if (staged.linked.isNotEmpty) ...[
          const SectionHeader('Vinculados por você'),
          for (final p in staged.linked)
            LinkedPairCard(key: ValueKey(p.imported.id), pair: p),
        ],
        if (staged.notFound.isNotEmpty) ...[
          SectionHeader(
            card ? 'Não encontrados na fatura' : 'Não encontrados no extrato',
          ),
          for (final m in staged.notFound)
            NotFoundTile(key: ValueKey(m.id), manual: m),
        ],
        if (rows.any(needsAttention)) ...[
          const SectionHeader('Novos para conferir'),
          for (final r in rows)
            if (needsAttention(r)) tile(r),
        ],
        TotalMismatchWarning(batch: batch),
        ReceiptDetails(
          open: detailsOpen,
          onToggle: onToggleDetails,
          batch: batch,
          staged: staged,
          summary: summary,
          calmTiles: [
            for (final r in rows)
              if (!needsAttention(r)) tile(r),
          ],
        ),
      ],
    );
  }
}
