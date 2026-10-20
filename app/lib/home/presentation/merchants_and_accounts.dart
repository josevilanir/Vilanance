import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';

/// T02 item 6a: os cinco estabelecimentos com mais gasto no mês.
class TopMerchants extends StatelessWidget {
  const TopMerchants({required this.data, required this.discreet, super.key});

  static const _limit = 5;

  final HomeData data;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final top =
        data.summary.spentByMerchant.entries.where((e) => e.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    if (top.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Maiores estabelecimentos'),
        for (final (i, e) in top.take(_limit).indexed)
          SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${i + 1}',
                      style: text.bodySmall!.copyWith(color: c.textVariant),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      e.key,
                      style: text.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    formatBrl(e.value, discreet: discreet),
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// T02 item 6b: quanto saiu por conta.
class SpendByAccount extends StatelessWidget {
  const SpendByAccount({required this.data, required this.discreet, super.key});

  final HomeData data;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final total = data.summary.spentCents;
    final rows =
        data.summary.spentByAccount.entries.where((e) => e.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    if (rows.isEmpty || total <= 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Gastos por conta'),
        for (final e in rows)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        data.accounts[e.key]?.name ?? 'Conta arquivada',
                        style: text.bodyMedium,
                      ),
                    ),
                    Text(
                      formatBrl(e.value, discreet: discreet),
                      style: text.bodyMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: BudgetBar(
                        fraction: e.value / total,
                        color: c.textVariant,
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${(e.value * 100 / total).round()}%',
                        textAlign: TextAlign.end,
                        style: text.bodySmall!.copyWith(color: c.textVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
