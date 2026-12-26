import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../people/presentation/balance_text.dart';
import '../../theme/tokens.dart';

class SharedTotalLine extends StatelessWidget {
  const SharedTotalLine({
    required this.summary,
    required this.discreet,
    super.key,
  });

  final MonthSummary summary;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    if (summary.othersSpentCents <= 0) return const SizedBox.shrink();
    final total = moneyText(summary.totalSpentCents, discreet: discreet);
    return Text(
      '$total com a parte dos outros',
      style: Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(color: context.colors.textVariant),
    );
  }
}
