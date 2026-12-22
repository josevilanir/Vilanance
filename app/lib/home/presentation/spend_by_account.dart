import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';
import 'home_card.dart';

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

    return HomeCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const HomeCardTitle('Por conta'),
          for (final e in rows)
            Padding(
              key: ValueKey((e.key, data.month)),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      Text(
                        data.accounts[e.key]?.name ?? 'Conta arquivada',
                        style: text.bodyMedium,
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
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${(e.value * 100 / total).round()}%',
                            style: text.bodySmall!.copyWith(
                              color: c.textVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
