import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_providers.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/budgets_screen_providers.dart';
import '../application/tracking_service.dart';
import 'budget_editor_sheet.dart';
import 'budget_texts.dart';
import 'budget_tiles.dart';
import 'reference_income_tile.dart';

/// T12 Tetos e acompanhamento: o que acompanhar e com que limite (R3, R10).
class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(budgetsScreenProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Tetos e acompanhamento')),
      body: switch (data) {
        AsyncValue(:final value?) => _Body(data: value),
        AsyncError(:final error) => Center(
          child: Text('Não consegui abrir os tetos: $error'),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.data});

  final BudgetsScreenData data;

  Future<void> _untrack(
    BuildContext context,
    WidgetRef ref,
    BudgetLine line,
  ) async {
    final budget = line.budget;
    if (budget != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Deixar de acompanhar ${line.category.name}?'),
          content: const Text(
            'O teto é encerrado a partir deste mês. Os lançamentos não mudam.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Deixar de acompanhar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await ref
        .read(trackingServiceProvider)
        .setTracked(line.category.id, tracked: false);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discreet = ref.watch(discreetModeProvider);
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium!.copyWith(color: c.textVariant);
    return ListView(
      padding: EdgeInsets.only(
        bottom: 32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                incomeBaseText(data.base, data.month, discreet: discreet),
                style: muted,
              ),
              Text(
                'Soma dos tetos: '
                '${formatBrl(data.limitSumCents, discreet: discreet)}',
                style: text.titleSmall,
              ),
              if (data.percentOverIncome)
                Text(
                  'Os tetos em % passam de 100% das entradas.',
                  style: text.bodySmall!.copyWith(color: c.warning),
                ),
            ],
          ),
        ),
        const ReferenceIncomeTile(),
        const SectionHeader('Acompanhadas'),
        if (data.tracked.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Nenhuma categoria acompanhada ainda.', style: muted),
          ),
        for (final line in data.tracked)
          TrackedBudgetTile(
            key: ValueKey(line.category.id),
            line: line,
            discreet: discreet,
            onEdit: () => showBudgetEditor(context, line: line, data: data),
            onUntrack: () => _untrack(context, ref, line),
          ),
        const SectionHeader('Não acompanhadas'),
        for (final line in data.untracked)
          UntrackedBudgetTile(
            line: line,
            discreet: discreet,
            onTrack: () => ref
                .read(trackingServiceProvider)
                .setTracked(line.category.id, tracked: true),
          ),
      ],
    );
  }
}
