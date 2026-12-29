import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../months/application/selected_month_provider.dart';
import '../../../settings/application/settings_providers.dart';
import '../../../theme/tokens.dart';
import '../../application/transaction_filter.dart';
import '../../application/transactions_list_providers.dart';
import 'kind_segments.dart';

TransactionList? watchCurrentList(WidgetRef ref) {
  final data = ref.watch(transactionGroupsProvider);
  final month = ref.watch(selectedMonthProvider);
  if (data.hasError || data.value?.month != month) return null;
  return data.value;
}

class ResultStrip extends ConsumerWidget {
  const ResultStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final list = watchCurrentList(ref);
    final latest = list ?? ref.watch(transactionGroupsProvider).value;
    final discreet = ref.watch(discreetModeProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: double.infinity,
          minHeight: 48,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runAlignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            const KindSegments(),
            Visibility(
              visible: list != null,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: Text(
                latest == null
                    ? ''
                    : _summary(latest, filter.segment, discreet),
                style: Theme.of(context).textTheme.bodySmall!.copyWith(
                  color: context.colors.textVariant,
                ),
              ),
            ),
            if (filter != TransactionFilter())
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: ref
                    .read(transactionFilterProvider.notifier)
                    .clearFilters,
                child: const Text('Limpar filtros'),
              ),
          ],
        ),
      ),
    );
  }

  String _summary(TransactionList list, KindSegment segment, bool discreet) {
    final noun = list.count == 1 ? 'lançamento' : 'lançamentos';
    final (side, cents) = segment == KindSegment.income
        ? ('entradas', list.incomeCents)
        : ('gastos', list.spentCents);
    return '${list.count} $noun · $side '
        '${formatBrl(cents, discreet: discreet)}';
  }
}
