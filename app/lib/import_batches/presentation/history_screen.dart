import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/batch_history_service.dart';

/// T11 Histórico de recebimentos: lotes com arquivo, conta, período, status
/// e contagens; retomar o pendente; desfazer um confirmado (R11.11).
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(batchHistoryProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico de recebimentos')),
      body: switch (items) {
        null => const Center(child: CircularProgressIndicator()),
        [] => const Center(child: Text('Nenhum arquivo recebido ainda.')),
        final list => ListView(
          children: [for (final i in list) _HistoryTile(item: i)],
        ),
      },
    );
  }
}

class _HistoryTile extends ConsumerWidget {
  const _HistoryTile({required this.item});

  final BatchHistoryItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = item.batch;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final (status, color) = switch (b.status) {
      BatchStatus.staging => ('Pendente', c.primary),
      BatchStatus.confirmed => ('Confirmado', c.positive),
      BatchStatus.discarded => ('Descartado', c.textVariant),
      BatchStatus.undone => ('Desfeito', c.textVariant),
    };
    final period = b.periodStart == null
        ? ''
        : '${dayMonth(b.periodStart!)} a ${fullDate(b.periodEnd!)}';
    final counts = b.status == BatchStatus.confirmed
        ? '${item.newCount} novos · ${item.mergedCount} unidos · '
              '${b.ignoredCount} ignorados'
        : '${b.readCount} lidos · ${b.ignoredCount} ignorados';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(b.fileName, style: text.titleSmall)),
              Text(status, style: text.labelMedium!.copyWith(color: color)),
              const SizedBox(width: 8),
            ],
          ),
          Text(
            [?item.accountName, period].where((s) => s.isNotEmpty).join(' · '),
          ),
          Text(counts, style: text.bodySmall!.copyWith(color: c.textVariant)),
          if (b.status == BatchStatus.staging)
            TextButton(
              onPressed: () => context.push(Routes.receipt),
              child: const Text('Retomar'),
            ),
          if (b.status == BatchStatus.confirmed)
            TextButton(
              onPressed: () => _undo(context, ref),
              child: const Text('Desfazer recebimento'),
            ),
        ],
      ),
    );
  }

  /// R11.11: a confirmação explica o que acontece com cada lado.
  Future<void> _undo(BuildContext context, WidgetRef ref) async {
    final service = ref.read(batchHistoryServiceProvider);
    final preview = await service.undoPreview(item.batch.id);
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desfazer recebimento?'),
        content: Text(undoText(preview)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Desfazer'),
          ),
        ],
      ),
    );
    if (ok == true) await service.undo(item.batch.id);
  }
}

/// T11: "87 lançamentos importados serão apagados; seus 12 lançamentos
/// manuais que tinham sido unidos voltarão a aguardar fatura".
String undoText(UndoPreview p) {
  final imported = p.importedCount == 1
      ? '1 lançamento importado será apagado'
      : '${p.importedCount} lançamentos importados serão apagados';
  if (p.restoredCount == 0) return '$imported.';
  final restored = p.restoredCount == 1
      ? 'seu lançamento manual que tinha sido unido voltará a aguardar fatura'
      : 'seus ${p.restoredCount} lançamentos manuais que tinham sido unidos '
            'voltarão a aguardar fatura';
  return '$imported; $restored.';
}
