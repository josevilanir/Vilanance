import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/app_database.dart';
import '../../../people/application/owner_choice.dart';
import '../../../people/application/people_providers.dart';
import '../../../people/presentation/owner_actions.dart';
import '../../../people/presentation/owner_text.dart';
import '../../../settings/application/settings_providers.dart';
import 'detail_row.dart';

class OwnerRow extends ConsumerWidget {
  const OwnerRow({required this.row, super.key});

  final TransactionRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shares = ref.watch(transactionSharesProvider(row.id)).value;
    final people = ref.watch(allPeopleProvider).value;
    final discreet = ref.watch(discreetModeProvider);
    final isIncome = isIncomeRow(row);
    final isReady = shares != null && people != null;
    final value = isReady
        ? ownerText(
            OwnerChoice.fromShares(shares, row.amountCents),
            amountCents: row.amountCents,
            people: people,
            isIncome: isIncome,
            discreet: discreet,
          )
        : '—';
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: DetailRow(
          label: isIncome ? 'De quem veio' : 'De quem é',
          value: value,
          trailing: const Icon(Icons.expand_more_rounded),
          onTap: isReady
              ? () => chooseOwner(context, ref, row, shown: shares)
              : null,
        ),
      ),
    );
  }
}
