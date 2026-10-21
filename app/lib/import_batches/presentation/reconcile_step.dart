import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/receive_service.dart';
import '../application/staged_batch.dart';
import '../application/wizard_providers.dart';
import 'not_found_section.dart';
import 'pair_tiles.dart';
import 'reconcile_texts.dart';
import 'wizard_footer.dart';

/// Etapa 3 — Conciliar ⭐: garantir que nada conte duas vezes e mostrar o que
/// escapou do controle. Quatro seções, nesta ordem (T05).
class ReconcileStep extends ConsumerWidget {
  const ReconcileStep({required this.batch, super.key});

  final ImportBatchRow batch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staged = ref.watch(stagedBatchProvider(batch.id)).value;
    if (staged == null) return const Center(child: CircularProgressIndicator());
    final accounts = ref.watch(accountsProvider).value ?? const <AccountRow>[];
    final card =
        accounts.where((a) => a.id == batch.accountId).firstOrNull?.kind ==
        AccountKind.creditCard;
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    final empty =
        staged.pairs.isEmpty &&
        staged.notFound.isEmpty &&
        staged.notLaunched.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text('Conciliar', style: text.headlineSmall),
              ),
              if (staged.awaitingNext.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    awaitingNextText(
                      staged.awaitingNext.length,
                      staged.period.end,
                      card: card,
                    ),
                    style: text.bodyMedium!.copyWith(color: c.textVariant),
                  ),
                ),
              if (empty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Nenhum lançamento seu para conferir neste período.',
                    style: text.bodyLarge,
                  ),
                ),
              ..._suggested(staged),
              ..._notFound(staged, card: card),
              ..._notLaunched(ref, staged),
              ..._automatic(staged),
            ],
          ),
        ),
        WizardFooter(
          primary: 'Continuar',
          onPrimary: () =>
              ref.read(receiveServiceProvider).setStep(batch.id, 4),
        ),
      ],
    );
  }

  List<Widget> _suggested(StagedBatch s) => [
    if (s.suggested.isNotEmpty) ...[
      const SectionHeader('Precisam de confirmação'),
      for (final p in s.suggested) SuggestedPairCard(pair: p),
    ],
  ];

  List<Widget> _notFound(StagedBatch s, {required bool card}) => [
    if (s.notFound.isNotEmpty) ...[
      SectionHeader(
        card ? 'Não encontrados na fatura' : 'Não encontrados no extrato',
      ),
      for (final m in s.notFound) NotFoundTile(key: ValueKey(m.id), manual: m),
    ],
  ];

  List<Widget> _notLaunched(WidgetRef ref, StagedBatch s) {
    if (s.notLaunched.isEmpty) return const [];
    final names = {
      for (final c in ref.watch(categoriesProvider).value ?? <CategoryRow>[])
        c.id: c.name,
    };
    final byCategory = <String?, List<TransactionRow>>{};
    for (final r in s.notLaunched) {
      (byCategory[r.categoryId] ??= []).add(r);
    }
    return [
      const SectionHeader('Não lançados'),
      for (final MapEntry(:key, :value) in byCategory.entries)
        NotLaunchedGroup(
          title: notLaunchedText(value.length, names[key] ?? 'categoria'),
          rows: value,
        ),
    ];
  }

  List<Widget> _automatic(StagedBatch s) {
    final pairs = s.automatic.toList();
    if (pairs.isEmpty) return const [];
    return [
      const SectionHeader('Unidos automaticamente'),
      ExpansionTile(
        title: Text(
          pairs.length == 1
              ? '1 lançamento encontrado com mesma data e valor'
              : '${pairs.length} lançamentos encontrados com mesma data e '
                    'valor',
        ),
        children: [for (final p in pairs) AutomaticPairTile(pair: p)],
      ),
    ];
  }
}
