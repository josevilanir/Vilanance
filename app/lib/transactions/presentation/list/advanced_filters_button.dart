import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/tokens.dart';
import '../../application/transactions_list_providers.dart';
import 'advanced_filters_sheet.dart';

class AdvancedFiltersButton extends ConsumerWidget {
  const AdvancedFiltersButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final filter = ref.watch(transactionFilterProvider);
    final active = [
      filter.accountIds.isNotEmpty,
      filter.origin != null,
      filter.reconciliation != null,
      filter.transfersOnly,
    ].where((isActive) => isActive).length;
    final radius = BorderRadius.circular(VRadius.pill);
    void open() => showAdvancedFilters(context);
    return Semantics(
      key: const Key('transactions-advanced'),
      container: true,
      excludeSemantics: true,
      button: true,
      label: switch (active) {
        0 => 'Filtros avançados',
        1 => 'Filtros avançados, 1 ativo',
        _ => 'Filtros avançados, $active ativos',
      },
      onTap: open,
      child: SizedBox.square(
        dimension: 48,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            Material(
              color: c.surface1,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: active > 0 ? c.primary : c.divider),
              ),
              child: InkWell(
                onTap: open,
                borderRadius: radius,
                child: Icon(Icons.tune_rounded, color: c.text),
              ),
            ),
            if (active > 0)
              Positioned(
                top: -4,
                right: -4,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: radius,
                    ),
                    child: Text(
                      '$active',
                      textAlign: TextAlign.center,
                      textScaler: TextScaler.noScaling,
                      style: Theme.of(context).textTheme.labelMedium!.copyWith(
                        color: c.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
