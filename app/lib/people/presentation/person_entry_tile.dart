import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/people_providers.dart';
import 'balance_text.dart';
import 'owner_actions.dart';

class PersonEntryTile extends StatelessWidget {
  const PersonEntryTile({
    required this.item,
    required this.currentYear,
    required this.discreet,
    super.key,
  });

  final PersonEntry item;
  final int currentYear;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final row = item.entry;
    final meta = [
      fullDate(row.purchaseDate),
      if (row.installmentNumber != null) ...[
        '${row.installmentNumber}/${row.installmentTotal}',
        monthHeading(row.competence, currentYear: currentYear),
      ],
      if (row.type == TransactionType.refund) 'Estorno',
    ].join(' · ');
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push(Routes.transaction(row.id)),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.divider)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    children: [
                      Text(
                        isIncomeRow(row) ? 'Pagamento' : row.cleanDescription,
                        style: text.titleSmall,
                      ),
                      Text(
                        moneyText(-item.shareCents, discreet: discreet),
                        style: text.titleSmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  meta,
                  style: text.labelMedium!.copyWith(color: c.textVariant),
                ),
                if (item.shareCents != row.amountCents)
                  Text(
                    'de ${moneyText(row.amountCents.abs(), discreet: discreet)}',
                    style: text.labelMedium!.copyWith(color: c.textVariant),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
