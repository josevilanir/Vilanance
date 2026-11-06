import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../theme/choice_sheet.dart';
import '../../theme/input_dialogs.dart';
import '../../theme/money_input.dart';
import '../../theme/tokens.dart';
import '../application/batch_reading_service.dart';
import '../application/receive_service.dart';
import '../application/receipt_providers.dart';
import 'reading_parts.dart';

/// Recolhido: a conta lida, o período, as linhas ignoradas (R4.5) e a
/// conferência do total da fatura. Quem precisa trocar a conta ou conferir o
/// total abre; quem não precisa nem vê.
class ReadingDetails extends ConsumerWidget {
  const ReadingDetails({required this.batch, super.key});

  final ImportBatchRow batch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = ref.watch(batchReadingProvider(batch.id)).value;
    if (reading == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    final difference = reading.isCard && reading.printedTotalCents != null
        ? reading.printedTotalCents! - reading.readTotalCents
        : null;
    return ExpansionTile(
      title: const Text('Detalhes da leitura'),
      subtitle: difference == null || difference == 0
          ? Text(batch.fileName)
          : Text(
              'Total da fatura com diferença de ${formatBrl(difference.abs())}',
              style: text.bodySmall!.copyWith(color: c.warning),
            ),
      children: [
        InfoRow(
          label: 'Conta',
          value: reading.account?.name ?? '—',
          action: TextButton(
            onPressed: () => _changeAccount(context, ref, reading),
            child: const Text('Trocar'),
          ),
        ),
        InfoRow(
          label: 'Período',
          value:
              '${dayMonth(batch.periodStart!)} a ${fullDate(batch.periodEnd!)}',
        ),
        InfoRow(
          label: 'Leitura',
          value: '${batch.readCount} lidos, ${batch.ignoredCount} ignorados',
          action: reading.ignored.isEmpty
              ? null
              : TextButton(
                  onPressed: () => showIgnoredLines(context, reading.ignored),
                  child: const Text('Ver linhas'),
                ),
        ),
        if (reading.isCard)
          TotalCheck(reading: reading, onEdit: () => _editTotal(context, ref)),
        const SizedBox(height: 8),
      ],
    );
  }

  /// "Trocar": outra conta do mesmo tipo (R4.2, R5.5).
  Future<void> _changeAccount(
    BuildContext context,
    WidgetRef ref,
    BatchReading reading,
  ) async {
    final accounts = ref.read(accountsProvider).value ?? const <AccountRow>[];
    final kind = reading.account?.kind;
    final picked = await showChoiceSheet<String>(
      context,
      title: 'De qual conta é este arquivo?',
      options: [
        for (final a in accounts)
          if (a.kind == kind) (value: a.id, label: a.name, leading: null),
      ],
      current: reading.account?.id ?? '',
    );
    if (picked == null || picked.value == reading.account?.id) return;
    await ref
        .read(receiveServiceProvider)
        .changeAccount(batch.id, picked.value);
  }

  Future<void> _editTotal(BuildContext context, WidgetRef ref) async {
    final typed = await showTextInputDialog(
      context,
      title: 'Total da fatura',
      label: r'R$',
      keyboardType: TextInputType.number,
      inputFormatters: [CentsInputFormatter()],
    );
    if (typed == null) return;
    final cents = parseCents(typed);
    await ref
        .read(batchReadingServiceProvider)
        .setPrintedTotal(batch.id, cents == 0 ? null : cents);
  }
}
