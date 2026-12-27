import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../months/application/selected_month_provider.dart';
import '../../months/presentation/month_selector.dart';
import '../../settings/application/settings_providers.dart';
import '../application/investments_providers.dart';
import 'goal_card.dart';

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
          ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Semantics(
                header: true,
                child: Text('Investimentos', style: text.headlineSmall),
              ),
              const SizedBox(height: 12),
              GoalCard(
                netCents: summarizeMonth(month, ledger).netInvestedCents,
                goalCents: saved.investmentGoalCents,
                discreet: saved.discreetMode,
              ),
            ],
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
