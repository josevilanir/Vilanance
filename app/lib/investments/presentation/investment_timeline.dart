import 'dart:math';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/dates.dart';
import '../../theme/budget_bar.dart';
import '../../theme/tokens.dart';
import '../../theme/v_card.dart';
import 'unbroken_brl.dart';

const timelineMonths = 12;

class InvestmentTimeline extends StatelessWidget {
  const InvestmentTimeline({
    required this.month,
    required this.entries,
    required this.discreet,
    super.key,
  });

  final YearMonth month;
  final List<LedgerEntry> entries;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final summaries = [
      for (var back = 0; back < timelineMonths; back++)
        summarizeMonth(month.addMonths(-back), entries),
    ];
    final largest = summaries
        .expand((s) => [s.investedOutCents, s.investedInCents])
        .reduce(max);
    return VCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '12 meses até ${monthName(month)}',
            style: Theme.of(
              context,
            ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600),
          ),
          for (final summary in summaries)
            TimelineRow(
              key: ValueKey(summary.month),
              summary: summary,
              largestCents: largest,
              discreet: discreet,
            ),
        ],
      ),
    );
  }
}

class TimelineRow extends StatelessWidget {
  const TimelineRow({
    required this.summary,
    required this.largestCents,
    required this.discreet,
    super.key,
  });

  final MonthSummary summary;
  final int largestCents;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall!.copyWith(color: c.textVariant);
    final moves = [
      ('Aplicou', summary.investedOutCents, c.primary),
      ('Resgatou', summary.investedInCents, c.textVariant),
    ].where((move) => move.$2 > 0);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(monthTitle(summary.month), style: text.bodyMedium),
                if (moves.isEmpty) Text('Sem movimento', style: muted),
              ],
            ),
            for (final (label, cents, color) in moves) ...[
              const SizedBox(height: 4),
              Text(
                '$label ${unbrokenBrl(cents, discreet: discreet)}',
                style: muted,
              ),
              if (!discreet) ...[
                const SizedBox(height: 2),
                BudgetBar(fraction: cents / largestCents, color: color),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
