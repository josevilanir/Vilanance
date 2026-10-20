import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../import_batches/application/import_batch_providers.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/coverage_text.dart';

/// T02 item 2 (R4.8 / F08): "Continuar recebimento — Nubank Cartão, etapa
/// Conciliar". Só aparece com lote em staging.
class StagingStrip extends ConsumerWidget {
  const StagingStrip({super.key});

  static const _steps = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batch = ref.watch(stagingBatchProvider).value;
    if (batch == null) return const SizedBox.shrink();
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final account = accounts.where((a) => a.id == batch.accountId).firstOrNull;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final subtitle = [
      ?account?.name,
      'etapa ${wizardStepName(batch.wizardStep)}',
    ].join(', ');

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: c.divider)),
      ),
      child: InkWell(
        onTap: () => context.go(Routes.receive),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Continuar recebimento',
                      style: text.bodyMedium!.copyWith(
                        color: c.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: text.bodySmall!.copyWith(color: c.textVariant),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var i = 1; i <= _steps; i++)
                          Expanded(
                            child: Container(
                              height: 3,
                              margin: const EdgeInsets.only(right: 4),
                              color: i <= batch.wizardStep
                                  ? c.primary
                                  : c.divider,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textVariant),
            ],
          ),
        ),
      ),
    );
  }
}
