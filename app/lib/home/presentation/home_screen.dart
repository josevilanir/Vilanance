import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/lancar_sheet.dart';
import '../application/home_providers.dart';
import 'category_breakdown.dart';
import 'home_card.dart';
import 'invested_card.dart';
import 'month_header.dart';
import 'month_summary_section.dart';
import 'owed_card.dart';
import 'pending_action_card.dart';
import 'spend_by_account.dart';
import 'tracked_block.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(homeDataProvider);
    final discreet = ref.watch(discreetModeProvider);

    return Scaffold(
      appBar: HomeAppBar(shownMonth: data.hasError ? null : data.value?.month),
      body: switch (data) {
        AsyncValue(hasError: true) => const Center(
          child: Text('Não foi possível carregar o mês.'),
        ),
        AsyncValue(:final value?) => ListView(
          padding: EdgeInsets.only(
            bottom: 32 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            if (value.isEmpty)
              const SizedBox.shrink()
            else
              MonthSummarySection(data: value, discreet: discreet),
            PendingActionCard(data: value),
            TrackedBlock(data: value, discreet: discreet),
            InvestedCard(summary: value.summary, discreet: discreet),
            const OwedCard(),
            if (value.isEmpty)
              const _FirstEntry()
            else ...[
              CategoryBreakdown(data: value, discreet: discreet),
              SpendByAccount(data: value, discreet: discreet),
            ],
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// T02, sem nenhum lançamento no mês: "Lance seu primeiro gasto".
class _FirstEntry extends StatelessWidget {
  const _FirstEntry();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return HomeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.receipt_long_outlined, size: 48, color: c.textVariant),
          const SizedBox(height: 16),
          Text('Lance seu primeiro gasto', style: text.headlineLarge),
          const SizedBox(height: 8),
          Text(
            'Lance à mão só o que você quer controlar. No fechamento, a '
            'fatura do banco completa o resto sem contar nada duas vezes.',
            style: text.bodyMedium!.copyWith(color: c.textVariant),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => showLancarSheet(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Lançar'),
          ),
        ],
      ),
    );
  }
}
