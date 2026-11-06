import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../import_batches/presentation/staging_strip.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/lancar_sheet.dart';
import '../application/home_providers.dart';
import 'category_breakdown.dart';
import 'month_header.dart';
import 'month_summary_section.dart';
import 'spend_by_account.dart';
import 'tracked_block.dart';

/// T02 Início: "quanto já gastei do que eu quero controlar?" durante o mês e
/// "quanto gastei no total e com o quê?" depois do fechamento. Em andamento, o
/// total ainda não tem todos os bancos: Acompanhados vem antes dele.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final data = ref.watch(homeDataProvider(month));
    final discreet = ref.watch(discreetModeProvider);

    return Scaffold(
      appBar: const HomeAppBar(),
      body: switch (data) {
        AsyncValue(:final value?) => ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            const StagingStrip(),
            if (value.isEmpty) ...[
              TrackedBlock(data: value, discreet: discreet),
              const _FirstEntry(),
            ] else ...[
              if (value.completeness.status == MonthStatus.inProgress) ...[
                TrackedBlock(data: value, discreet: discreet),
                MonthSummarySection(data: value, discreet: discreet),
              ] else ...[
                MonthSummarySection(data: value, discreet: discreet),
                TrackedBlock(data: value, discreet: discreet),
              ],
              SpendByAccount(data: value, discreet: discreet),
              CategoryBreakdown(data: value, discreet: discreet),
            ],
          ],
        ),
        AsyncError() => const Center(
          child: Text('Não foi possível carregar o mês.'),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 0),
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
