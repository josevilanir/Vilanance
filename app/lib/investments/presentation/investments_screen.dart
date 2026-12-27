import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../months/application/selected_month_provider.dart';
import '../../months/presentation/month_selector.dart';
import '../../settings/application/settings_providers.dart';
import '../application/investments_providers.dart';
import 'goal_card.dart';
import 'investment_entries.dart';
import 'investment_notes.dart';
import 'investment_timeline.dart';
import 'saved_totals.dart';

class InvestmentsScreen extends ConsumerWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final entries = ref.watch(investmentLedgerProvider);
    final settings = ref.watch(settingsProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: MonthSelector(
          style: text.titleLarge!.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      body: switch ((entries, settings)) {
        (AsyncValue(hasError: true), _) ||
        (_, AsyncValue(hasError: true)) => const Center(
          child: Text('Não foi possível carregar os investimentos.'),
        ),
        (AsyncValue(value: final ledger?), AsyncValue(value: final saved?)) =>
          _InvestmentsBody(
            month: month,
            entries: ledger,
            goalCents: saved.investmentGoalCents,
            discreet: saved.discreetMode,
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _InvestmentsBody extends StatelessWidget {
  const _InvestmentsBody({
    required this.month,
    required this.entries,
    required this.goalCents,
    required this.discreet,
  });

  static const _gap = SizedBox(height: 12);

  final YearMonth month;
  final List<LedgerEntry> entries;
  final int? goalCents;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final monthCents = summarizeMonth(month, entries).netInvestedCents;
    final hasMoves = entries.any((e) => sideOf(e) == LedgerSide.investment);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Semantics(
          header: true,
          child: Text(
            'Investimentos',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        _gap,
        GoalCard(
          netCents: monthCents,
          goalCents: goalCents,
          discreet: discreet,
        ),
        _gap,
        if (hasMoves) ...[
          SavedTotals(
            month: month,
            monthCents: monthCents,
            balanceCents: investedBalance(entries, month),
            discreet: discreet,
          ),
          _gap,
          InvestmentTimeline(
            month: month,
            entries: entries,
            discreet: discreet,
          ),
          _gap,
          InvestmentEntries(month: month, entries: entries, discreet: discreet),
        ] else
          const NothingSavedNote(),
        _gap,
        const YieldNote(),
      ],
    );
  }
}
