import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/dates.dart';
import '../../../months/application/month_status_service.dart';
import '../../../theme/tokens.dart';

class CompleteMonthNotice extends ConsumerWidget {
  const CompleteMonthNotice({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = YearMonth.of(date);
    final isComplete =
        ref.watch(monthCompletenessProvider(month)).value?.status ==
        MonthStatus.complete;
    if (!isComplete) return const SizedBox.shrink();

    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, size: 16, color: c.warning),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${monthTitle(month)} já está completo: confira se '
                'este gasto já não veio na fatura ou no extrato.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall!.copyWith(color: c.warning),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
