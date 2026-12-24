import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../application/batch_reading_service.dart';
import '../application/receipt_providers.dart';

/// Linha "rótulo · valor · ação" dos detalhes da leitura.
class InfoRow extends StatelessWidget {
  const InfoRow({
    required this.label,
    required this.value,
    super.key,
    this.action,
  });

  final String label;
  final String value;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: text.bodyMedium!.copyWith(
                color: context.colors.textVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: text.bodyLarge)),
          ?action,
        ],
      ),
    );
  }
}

class TotalMismatchWarning extends ConsumerWidget {
  const TotalMismatchWarning({required this.batch, super.key});

  final ImportBatchRow batch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final difference = ref
        .watch(batchReadingProvider(batch.id))
        .value
        ?.totalDifferenceCents;
    if (difference == null || difference == 0) return const SizedBox.shrink();
    final discreet = ref.watch(discreetModeProvider);
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        discreet
            ? 'Total da fatura com diferença'
            : 'Total da fatura com diferença de ${formatBrl(difference.abs())}',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium!.copyWith(color: c.warning),
      ),
    );
  }
}

/// Conferência do total lido com o total impresso na fatura.
class TotalCheck extends StatelessWidget {
  const TotalCheck({required this.reading, required this.onEdit, super.key});

  final BatchReading reading;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final printed = reading.printedTotalCents;
    final difference = reading.totalDifferenceCents;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      decoration: BoxDecoration(
        color: c.surface1,
        borderRadius: BorderRadius.circular(VRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Conferência de total', style: text.titleSmall),
          const SizedBox(height: 8),
          _line(context, 'Total lido', formatBrl(reading.readTotalCents)),
          _line(
            context,
            'Total da fatura',
            printed == null ? '—' : formatBrl(printed),
          ),
          Row(
            children: [
              Expanded(
                child: switch (difference) {
                  null => Text(
                    'Informe o total impresso para conferir.',
                    style: text.bodySmall!.copyWith(color: c.textVariant),
                  ),
                  0 => Text(
                    '✓ Confere',
                    style: text.bodyMedium!.copyWith(color: c.positive),
                  ),
                  final d => Text(
                    'Diferença de ${formatBrl(d.abs())}',
                    style: text.bodyMedium!.copyWith(color: c.warning),
                  ),
                },
              ),
              TextButton(
                onPressed: onEdit,
                child: Text(printed == null ? 'Informar' : 'Alterar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.only(right: 8, bottom: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        ),
      ],
    ),
  );
}

/// R4.5: "Ver linhas" — o que foi ignorado e por quê.
Future<void> showIgnoredLines(
  BuildContext context,
  List<IgnoredLineView> lines,
) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.only(
          bottom: 16 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Linhas ignoradas', style: text.headlineSmall),
          ),
          for (final l in lines)
            ListTile(
              title: Text('Linha ${l.line}: ${l.reason}'),
              subtitle: Text(
                l.raw,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  },
);
