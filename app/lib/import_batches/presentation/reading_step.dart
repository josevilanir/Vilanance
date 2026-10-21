import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../theme/choice_sheet.dart';
import '../../theme/input_dialogs.dart';
import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/amount_field.dart';
import '../application/batch_reading_service.dart';
import '../application/batch_reconciliation_service.dart';
import '../application/receive_service.dart';
import '../application/wizard_providers.dart';
import 'reading_parts.dart';
import 'wizard_footer.dart';

/// Etapa 2 — Leitura: conta, período, "87 lidos, 2 ignorados", conferência
/// do total e prévia da conciliação.
class ReadingStep extends ConsumerStatefulWidget {
  const ReadingStep({required this.batch, super.key});

  final ImportBatchRow batch;

  @override
  ConsumerState<ReadingStep> createState() => _ReadingStepState();
}

class _ReadingStepState extends ConsumerState<ReadingStep> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final id = widget.batch.id;
    final reading = ref.watch(batchReadingProvider(id)).value;
    final preview = ref.watch(reconciliationPreviewProvider(id)).value;
    if (reading == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final b = reading.batch;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Leitura concluída', style: text.headlineSmall),
                    Text(
                      b.fileName,
                      style: text.bodyMedium!.copyWith(color: c.textVariant),
                    ),
                  ],
                ),
              ),
              InfoRow(
                label: 'Conta',
                value: reading.account?.name ?? '—',
                action: TextButton(
                  onPressed: () => _changeAccount(reading),
                  child: const Text('Trocar'),
                ),
              ),
              InfoRow(
                label: 'Período',
                value:
                    '${dayMonth(b.periodStart!)} a ${fullDate(b.periodEnd!)}',
              ),
              InfoRow(
                label: 'Leitura',
                value: '${b.readCount} lidos, ${b.ignoredCount} ignorados',
                action: reading.ignored.isEmpty
                    ? null
                    : TextButton(
                        onPressed: () =>
                            showIgnoredLines(context, reading.ignored),
                        child: const Text('Ver linhas'),
                      ),
              ),
              if (reading.isCard)
                TotalCheck(reading: reading, onEdit: () => _editTotal(reading)),
              if (preview != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(previewText(preview), style: text.bodyLarge),
                ),
            ],
          ),
        ),
        WizardFooter(primary: 'Continuar', onPrimary: _busy ? null : _continue),
      ],
    );
  }

  Future<void> _continue() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(batchReconciliationServiceProvider)
          .ensureReconciled(widget.batch.id);
      await ref.read(receiveServiceProvider).setStep(widget.batch.id, 3);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// "Trocar": outra conta do mesmo tipo (R4.2, R5.5).
  Future<void> _changeAccount(BatchReading reading) async {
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
        .changeAccount(widget.batch.id, picked.value);
  }

  Future<void> _editTotal(BatchReading reading) async {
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
        .setPrintedTotal(widget.batch.id, cents == 0 ? null : cents);
  }
}
