import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Etapa 1 (T05) — "Receber arquivo". Aparece no wizard sem lote e no topo da
/// aba Receber.
class ReceiveStartView extends StatelessWidget {
  const ReceiveStartView({required this.onPick, super.key});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Receber arquivo', style: text.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Exporte a fatura ou o extrato no app do banco e escolha o '
            'arquivo aqui.',
            style: text.bodyMedium!.copyWith(color: c.textVariant),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.description_outlined),
            label: const Text('Escolher arquivo'),
          ),
          const SizedBox(height: 8),
          Text(
            'CSV ou OFX · Nubank e Banco do Brasil',
            textAlign: TextAlign.center,
            style: text.bodySmall!.copyWith(color: c.textVariant),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.share_outlined, size: 18, color: c.textVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ou compartilhe direto do app do banco',
                  style: text.bodyMedium!.copyWith(color: c.textVariant),
                ),
              ),
            ],
          ),
          const _ExportHelp(),
        ],
      ),
    );
  }
}

/// "Como exportar do meu banco" (texto do protótipo).
class _ExportHelp extends StatelessWidget {
  const _ExportHelp();

  static const _nubank = [
    'Abra o app do Nubank e toque em Cartão de crédito.',
    'Escolha a fatura do mês.',
    'Toque em Exportar e selecione CSV.',
    'Compartilhe o arquivo com o Vilanance.',
  ];
  static const _bb = [
    'Abra o app do BB e entre em Extrato da conta corrente.',
    'Escolha o período.',
    'Toque em Exportar e selecione OFX.',
    'Compartilhe o arquivo com o Vilanance.',
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    Widget steps(String title, List<String> items, String note) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.titleSmall),
        const SizedBox(height: 4),
        for (final (i, item) in items.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('${i + 1}. $item', style: text.bodyMedium),
          ),
        Text(note, style: text.bodySmall!.copyWith(color: c.textVariant)),
        const SizedBox(height: 12),
      ],
    );
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(
          'Como exportar do meu banco',
          style: text.bodyMedium!.copyWith(color: c.primary),
        ),
        children: [
          steps(
            'Nubank · fatura do cartão (CSV)',
            _nubank,
            'Extrato da conta: use o CSV ou o OFX em Conta → Extrato.',
          ),
          steps(
            'Banco do Brasil · conta corrente (OFX)',
            _bb,
            'A fatura do cartão BB só sai em PDF, que chega na v0.2.',
          ),
        ],
      ),
    );
  }
}
