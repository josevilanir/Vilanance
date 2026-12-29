import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../people/presentation/shared_amount.dart';
import '../../theme/category_badge.dart';
import '../../theme/tokens.dart';
import 'category_line.dart';

class CategoryEntries extends StatelessWidget {
  const CategoryEntries({
    required this.title,
    required this.totalCents,
    required this.entries,
    required this.categories,
    required this.accounts,
    required this.discreet,
    required this.onOpenEntry,
    required this.onOpenStatement,
    super.key,
  });

  final String title;
  final int totalCents;
  final List<LedgerEntry> entries;
  final Map<String, CategoryRow> categories;
  final Map<String, AccountRow> accounts;
  final bool discreet;
  final ValueChanged<String> onOpenEntry;
  final VoidCallback onOpenStatement;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(
      context,
    ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(title, style: text),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatBrl(totalCents, discreet: discreet),
                  key: const Key('category-total'),
                  style: text,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: entries.length,
            itemBuilder: (context, i) => _line(context, entries[i]),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              4,
              12,
              8 + MediaQuery.paddingOf(context).bottom,
            ),
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onOpenStatement,
              child: const Text('Ver no Extrato'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _line(BuildContext context, LedgerEntry entry) {
    final category = categories[entry.categoryId];
    final name = entry.merchant ?? categoryName(category);
    final detail = [
      dayMonth(entry.purchaseDate),
      ?accounts[entry.accountId]?.name,
    ].join(' · ');
    final value = formatBrl(entry.ownCents, signed: true, discreet: discreet);
    final isShared = entry.othersCents != 0;
    final spoken = [
      name,
      detail,
      value,
      if (isShared) fullAmountText(entry.amountCents, discreet: discreet),
    ].join(', ');
    return CategoryLine(
      key: ValueKey(('category-entry', entry.id)),
      leading: CategoryBadge(
        icon: category?.icon,
        hue: category?.colorHue,
        size: 32,
      ),
      name: name,
      value: value,
      semanticLabel: spoken,
      selected: false,
      onTap: () => onOpenEntry(entry.id),
      below: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(
            detail,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: context.colors.textVariant),
          ),
          if (isShared)
            FullAmount(fullCents: entry.amountCents, discreet: discreet),
        ],
      ),
    );
  }
}
