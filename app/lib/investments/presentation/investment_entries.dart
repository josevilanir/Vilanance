import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../../theme/v_card.dart';
import 'unbroken_brl.dart';

class InvestmentEntries extends StatelessWidget {
  const InvestmentEntries({
    required this.month,
    required this.entries,
    required this.discreet,
    super.key,
  });

  final YearMonth month;
  final List<LedgerEntry> entries;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = [
      for (final e in entries)
        if (e.competence == month && sideOf(e) == LedgerSide.investment) e,
    ];
    return VCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Lançamentos do mês',
              style: text.titleMedium!.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Nenhum aporte ou resgate em ${monthName(month)}.',
                style: text.bodyMedium!.copyWith(
                  color: context.colors.textVariant,
                ),
              ),
            ),
          for (final e in shown)
            InvestmentEntryTile(
              key: ValueKey(e.id),
              entry: e,
              discreet: discreet,
            ),
        ],
      ),
    );
  }
}

class InvestmentEntryTile extends StatelessWidget {
  const InvestmentEntryTile({
    required this.entry,
    required this.discreet,
    super.key,
  });

  final LedgerEntry entry;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final kind = entry.ownCents < 0 ? 'Aporte' : 'Resgate';
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push(Routes.transaction(entry.id)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    children: [
                      Text(entry.merchant ?? kind, style: text.titleSmall),
                      Text(
                        unbrokenBrl(entry.ownCents.abs(), discreet: discreet),
                        style: text.titleSmall,
                      ),
                    ],
                  ),
                  Text(
                    '$kind · ${fullDate(entry.purchaseDate)}',
                    style: text.labelMedium!.copyWith(
                      color: context.colors.textVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
