import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../theme/v_card.dart';

class ReceiptSummaryCard extends ConsumerWidget {
  const ReceiptSummaryCard({
    required this.entryCount,
    required this.mergedCount,
    required this.spentCents,
    super.key,
  });

  static const _gap = 16.0;
  static const _lineGap = 4.0;

  final int entryCount;
  final int mergedCount;
  final int spentCents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discreet = ref.watch(discreetModeProvider);
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium!.copyWith(color: context.colors.textVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: VCard(
        padding: const EdgeInsets.all(16),
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Text(
                  '${formatBrl(spentCents, discreet: discreet)} em gastos',
                  style: text.headlineSmall,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: _gap,
                runSpacing: _lineGap,
                children: [
                  Text(
                    entryCount == 1
                        ? '1 lançamento'
                        : '$entryCount lançamentos',
                    style: muted,
                  ),
                  if (mergedCount > 0)
                    Text(
                      mergedCount == 1
                          ? '1 unido aos seus'
                          : '$mergedCount unidos aos seus',
                      style: muted,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
