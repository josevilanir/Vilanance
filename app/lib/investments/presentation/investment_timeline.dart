import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/dates.dart';
import '../../theme/tokens.dart';
import '../../theme/v_card.dart';
import 'balance_line_painter.dart';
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
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall!.copyWith(color: context.colors.textVariant);
    final months = [
      for (var back = timelineMonths - 1; back >= 0; back--)
        month.addMonths(-back),
    ];
    final moved = [
      for (final shown in months.reversed) summarizeMonth(shown, entries),
    ].where((s) => s.investedOutCents > 0 || s.investedInCents > 0);
    return VCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '12 meses até ${monthName(month)}',
            style: text.titleMedium!.copyWith(fontWeight: FontWeight.w600),
          ),
          if (!discreet) ...[
            const SizedBox(height: 12),
            Text('Guardado acumulado (estimado)', style: muted),
            const SizedBox(height: 8),
            _BalanceLine(
              months: months,
              balances: [
                for (final shown in months) investedBalance(entries, shown),
              ],
            ),
          ],
          if (moved.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('Sem movimento nos últimos 12 meses', style: muted),
            ),
          for (final summary in moved)
            TimelineRow(
              key: ValueKey(summary.month),
              summary: summary,
              discreet: discreet,
            ),
        ],
      ),
    );
  }
}

class _BalanceLine extends StatelessWidget {
  const _BalanceLine({required this.months, required this.balances});

  static const _height = 96.0;

  final List<YearMonth> months;
  final List<int> balances;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label:
          'Guardado acumulado: '
          '${unbrokenBrl(balances.first, discreet: false)} em '
          '${monthTitle(months.first)}, '
          '${unbrokenBrl(balances.last, discreet: false)} em '
          '${monthTitle(months.last)}',
      child: CustomPaint(
        size: const Size.fromHeight(_height),
        painter: BalanceLinePainter(
          balances: balances,
          color: c.primary,
          baselineColor: c.divider,
        ),
      ),
    );
  }
}

class TimelineRow extends StatelessWidget {
  const TimelineRow({required this.summary, required this.discreet, super.key});

  final MonthSummary summary;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall!.copyWith(color: context.colors.textVariant);
    final moves = [
      ('Aplicou', summary.investedOutCents),
      ('Resgatou', summary.investedInCents),
    ].where((move) => move.$2 > 0);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(monthTitle(summary.month), style: text.bodyMedium),
            for (final (label, cents) in moves)
              Text(
                '$label ${unbrokenBrl(cents, discreet: discreet)}',
                style: muted,
              ),
          ],
        ),
      ),
    );
  }
}
