import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../database/app_database.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/import_batch_providers.dart';

class StagingStrip extends ConsumerWidget {
  const StagingStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batch = ref.watch(stagingBatchProvider).value;
    if (batch == null) return const SizedBox.shrink();

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: context.colors.divider),
        ),
      ),
      child: ResumeReceipt(batch),
    );
  }
}

class ResumeReceipt extends ConsumerWidget {
  const ResumeReceipt(
    this.batch, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 8, 12),
  });

  final ImportBatchRow batch;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final account = accounts.where((a) => a.id == batch.accountId).firstOrNull;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final subtitle = [?account?.name, 'aguardando sua confirmação'].join(', ');

    return InkWell(
      onTap: () => context.push(Routes.receipt),
      child: Padding(
        padding: padding,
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
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textVariant),
          ],
        ),
      ),
    );
  }
}
