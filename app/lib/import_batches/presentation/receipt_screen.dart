import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/import_batch_providers.dart';
import '../application/receive_service.dart';
import 'coverage_list.dart';
import 'receipt_result.dart';
import 'receive_actions.dart';
import 'receive_start_view.dart';

/// T05 Recebimento: escolher o arquivo e, com o lote em staging, o resultado
/// numa tela só. O lote em staging é o estado (R4.8): sair e voltar reabre
/// exatamente onde parou (F08).
class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staging = ref.watch(stagingBatchProvider);
    void pick([String? accountId]) => unawaited(
      ReceiveActions(context, ref).pickAndStart(suggestedAccountId: accountId),
    );
    return switch (staging) {
      AsyncValue(:final value?) => _Receipt(batch: value),
      AsyncData() => _Receipt(
        batch: null,
        body: ListView(
          padding: EdgeInsets.only(
            bottom: 24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            ReceiveStartView(onPick: pick),
            CoverageList(onReceive: pick),
          ],
        ),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Não consegui abrir o recebimento: $error')),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _Receipt extends ConsumerWidget {
  const _Receipt({required this.batch, this.body});

  final ImportBatchRow? batch;
  final Widget? body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batch = this.batch;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final account = accounts.where((a) => a.id == batch?.accountId).firstOrNull;
    final subtitle = batch == null
        ? 'Novo recebimento'
        : [
            ?account?.name,
            '${dayMonth(batch.periodStart!)} a ${fullDate(batch.periodEnd!)}',
          ].join(' · ');

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recebimento', style: text.titleSmall),
            Text(
              subtitle,
              style: text.labelMedium!.copyWith(color: c.textVariant),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => _leave(context),
          ),
          if (batch != null) _DiscardMenu(batch: batch),
        ],
      ),
      body: body ?? ReceiptResult(batch: batch!),
    );
  }
}

/// X: sai mantendo o lote em staging (R4.8).
void _leave(BuildContext context) =>
    context.canPop() ? context.pop() : context.go(Routes.receive);

/// Menu → "Descartar recebimento" (R4.4).
class _DiscardMenu extends ConsumerWidget {
  const _DiscardMenu({required this.batch});

  final ImportBatchRow batch;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<void>(
    tooltip: 'Mais opções',
    icon: const Icon(Icons.more_vert_rounded),
    itemBuilder: (context) => [
      PopupMenuItem(
        onTap: () => _discard(context, ref),
        child: const Text('Descartar recebimento'),
      ),
    ],
  );

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar recebimento?'),
        content: const Text(
          'Tudo o que veio deste arquivo será apagado. Seus lançamentos não '
          'mudam.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(receiveServiceProvider).discard(batch.id);
    if (context.mounted) _leave(context);
  }
}
