import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../theme/tokens.dart';

/// T06 item 4: como pagou, com a consequência embaixo (R9.4).
class AccountPicker extends StatelessWidget {
  const AccountPicker({
    required this.accounts,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final List<AccountRow> accounts;
  final String selectedId;
  final ValueChanged<String> onSelected;

  static String consequence(AccountRow account) => switch (account.kind) {
    AccountKind.wallet => 'Dinheiro: não será conferido',
    AccountKind.creditCard => 'Será conferido na fatura do ${account.name}',
    AccountKind.checking => 'Será conferido no extrato do ${account.name}',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final selected = accounts.firstWhere((a) => a.id == selectedId);
    final conferred = selected.kind != AccountKind.wallet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Como pagou',
          style: text.labelMedium!.copyWith(color: c.textVariant),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final account in accounts)
              ChoiceChip(
                label: Text(account.name),
                selected: account.id == selectedId,
                onSelected: (_) => onSelected(account.id),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              conferred ? Icons.receipt_long_outlined : Icons.payments_outlined,
              size: 16,
              color: c.textVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                consequence(selected),
                style: text.bodySmall!.copyWith(color: c.textVariant),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
