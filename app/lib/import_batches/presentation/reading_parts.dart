import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../application/batch_reading_service.dart';
import '../application/batch_reconciliation_service.dart';

/// Etapa 2: "12 dos seus lançamentos foram encontrados · 2 precisam de
/// confirmação · 1 não apareceu".
String previewText(ReconciliationPreview p) {
  if (p.found == 0 && p.notFound == 0) {
    return 'Nenhum lançamento seu para conferir neste período.';
  }
  String plural(int n, String one, String many) => n == 1 ? one : many;
  return [
    if (p.found > 0)
      '${p.found} ${plural(p.found, 'dos seus lançamentos foi encontrado', 'dos seus lançamentos foram encontrados')}',
    if (p.toConfirm > 0)
      '${p.toConfirm} ${plural(p.toConfirm, 'precisa', 'precisam')} de confirmação',
    if (p.notFound > 0)
      '${p.notFound} não ${plural(p.notFound, 'apareceu', 'apareceram')}',
  ].join(' · ');
}

/// Linha "rótulo · valor · ação" da Etapa 2.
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
    final difference = printed == null
        ? null
        : printed - reading.readTotalCents;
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
        padding: const EdgeInsets.only(bottom: 16),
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
