import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/coverage_providers.dart';
import '../application/import_batch_providers.dart';
import 'receive_actions.dart';
import 'receive_start_view.dart';
import 'staging_strip.dart';

/// Aba Receber (T05): sem lote pendente, "Escolher arquivo" e, abaixo, cada
/// conta com a cobertura e o seu "Receber" (R4.2), mais o atalho para o
/// Histórico (T11). Com lote, "Continuar recebimento" (R4.7).
class ReceiveTabScreen extends ConsumerWidget {
  const ReceiveTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(stagingBatchProvider).value != null;
    final coverage = ref.watch(accountCoverageProvider).value ?? const [];
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Receber')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (pending)
            const StagingStrip()
          else
            ReceiveStartView(onPick: () => _pick(context, ref)),
          const SectionHeader('Cobertura'),
          if (coverage.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Nenhuma conta do banco ainda. Ela é criada no primeiro '
                'recebimento.',
                style: TextStyle(color: c.textVariant),
              ),
            ),
          for (final (:account, :coveredUntil) in coverage)
            ListTile(
              title: Text(account.name),
              subtitle: Text(
                coveredUntil == null
                    ? 'Nada recebido ainda'
                    : 'Recebido até ${dayMonth(coveredUntil)}',
              ),
              trailing: pending
                  ? null
                  : TextButton(
                      onPressed: () =>
                          _pick(context, ref, suggestedAccountId: account.id),
                      child: const Text('Receber'),
                    ),
            ),
          ListTile(
            leading: const Icon(Icons.history_rounded),
            title: const Text('Histórico de recebimentos'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(Routes.receiptHistory),
          ),
        ],
      ),
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref, {
    String? suggestedAccountId,
  }) async {
    final started = await ReceiveActions(
      context,
      ref,
    ).pickAndStart(suggestedAccountId: suggestedAccountId);
    if (started && context.mounted) await context.push(Routes.receipt);
  }
}
