import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../accounts/application/accounts_provider.dart';
import '../../../database/app_database.dart';
import '../../../theme/category_color.dart';
import '../../../theme/tokens.dart';
import '../../application/transactions_list_providers.dart';

class AccountFilterRow extends ConsumerWidget {
  const AccountFilterRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      transactionFilterProvider.select((f) => f.accountIds),
    );
    final set = ref.read(transactionFilterProvider.notifier);
    final active = ref.watch(accountsProvider).value ?? const <AccountRow>[];
    final all = ref.watch(allAccountsProvider).value ?? const <AccountRow>[];
    final activeIds = {for (final a in active) a.id};
    final options = [
      for (final a in all)
        if (selected.contains(a.id) && !activeIds.contains(a.id)) a,
      ...active,
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 8,
        children: [
          _AccountPill(
            label: 'Todas as contas',
            isSelected: selected.isEmpty,
            onTap: () => set.setAccounts(const {}),
          ),
          for (final a in options)
            _AccountPill(
              key: ValueKey(a.id),
              label: a.name,
              institution: a.institution,
              isSelected: selected.contains(a.id),
              onTap: () => set.toggleAccount(a.id),
            ),
        ],
      ),
    );
  }
}

class _AccountPill extends StatelessWidget {
  const _AccountPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.institution,
    super.key,
  });

  final String label;
  final Institution? institution;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final brightness = Theme.of(context).brightness;
    final radius = BorderRadius.circular(VRadius.search);
    final dot = switch (institution) {
      Institution.nubank => categoryColor(310, brightness),
      Institution.bancoDoBrasil => categoryColor(95, brightness),
      Institution.other => categoryColor(250, brightness),
      Institution.none || null => c.outline,
    };
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? c.primary.withValues(alpha: 0.11)
                      : c.surface1,
                  border: Border.all(color: isSelected ? c.primary : c.divider),
                  borderRadius: radius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    if (institution != null)
                      isSelected
                          ? Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: c.primary,
                            )
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                color: dot,
                                shape: BoxShape.circle,
                              ),
                              child: const SizedBox.square(dimension: 10),
                            ),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                        color: isSelected ? c.primary : c.text,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
