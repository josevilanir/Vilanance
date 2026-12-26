import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../theme/tokens.dart';
import '../../application/transaction_filter.dart';
import 'transaction_tile_parts.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.row,
    required this.category,
    required this.account,
    required this.state,
    required this.discreet,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    super.key,
    this.selectionMode = false,
    this.sharedWith,
  });

  static const _maxInlineScale = 1.3;

  final TransactionRow row;
  final CategoryRow? category;
  final AccountRow? account;
  final ReconciliationFilter? state;
  final String? sharedWith;
  final bool discreet;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final kind = kindOf(row);
    final reconciled = state == ReconciliationFilter.reconciled;
    final tags = transactionTags(row, state, text.labelMedium!, c);
    final meta = [
      category?.name ?? 'Sem categoria',
      ?account?.name,
    ].join(' · ');

    final stacked = MediaQuery.textScalerOf(context).scale(1) > _maxInlineScale;
    final amount = TileAmount(
      row: row,
      kind: kind,
      discreet: discreet,
      alignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.end,
    );

    return Material(
      color: selected ? c.surface1 : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.divider)),
          ),
          child: Row(
            children: [
              TileMarker(
                selectionMode: selectionMode,
                selected: selected,
                transfer: kind == KindFilter.transfer,
                category: category,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.cleanDescription,
                      style: text.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text.rich(
                      TextSpan(
                        text: meta,
                        children: [
                          for (final t in tags) ...[
                            const TextSpan(text: ' · '),
                            t,
                          ],
                        ],
                      ),
                      style: text.labelMedium!.copyWith(color: c.textVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (sharedWith case final who?)
                      Text(
                        who,
                        style: text.labelMedium!.copyWith(color: c.textVariant),
                      ),
                    if (stacked) amount,
                  ],
                ),
              ),
              if (reconciled)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.link_rounded,
                    size: 16,
                    color: c.textVariant,
                    semanticLabel: 'Conciliado',
                  ),
                ),
              if (!stacked) ...[const SizedBox(width: 8), amount],
            ],
          ),
        ),
      ),
    );
  }
}
