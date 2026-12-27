import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/dates.dart';
import '../../theme/tokens.dart';
import '../../theme/v_card.dart';
import 'unbroken_brl.dart';

class SavedTotals extends StatelessWidget {
  const SavedTotals({
    required this.month,
    required this.monthCents,
    required this.balanceCents,
    required this.discreet,
    super.key,
  });

  final YearMonth month;
  final int monthCents;
  final int balanceCents;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final name = monthName(month);
    return VCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Figure(
            label: 'Guardado em $name',
            amount: unbrokenBrl(monthCents, discreet: discreet),
          ),
          const SizedBox(height: 16),
          _Figure(
            label: 'Guardado até $name (estimado)',
            amount: unbrokenBrl(balanceCents, discreet: discreet),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.amount});

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.bodySmall!.copyWith(color: context.colors.textVariant),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: text.titleLarge!.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
