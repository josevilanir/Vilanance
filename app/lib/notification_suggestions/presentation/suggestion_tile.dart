import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../theme/category_badge.dart';
import '../../theme/tokens.dart';
import '../application/review_queue.dart';

class SuggestionTile extends StatelessWidget {
  const SuggestionTile({
    required this.item,
    required this.category,
    required this.account,
    required this.isDiscreet,
    required this.onAccept,
    required this.onDiscard,
    required this.onDismissed,
    required this.onTap,
    super.key,
  });

  final ReviewItem item;
  final CategoryRow? category;
  final AccountRow? account;
  final bool isDiscreet;
  final Future<bool> Function() onAccept;
  final Future<bool> Function() onDiscard;
  final VoidCallback onDismissed;
  final VoidCallback onTap;

  Future<void> _runAndDismiss(Future<bool> Function() action) async {
    if (await action()) onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final acceptHint = _SwipeHint(
      icon: Icons.check_rounded,
      label: 'Aceitar',
      color: c.positive,
      isStart: true,
    );
    final discardHint = _SwipeHint(
      icon: Icons.close_rounded,
      label: 'Descartar',
      color: c.danger,
      isStart: false,
    );
    return Semantics(
      customSemanticsActions: {
        if (!item.isHeld)
          const CustomSemanticsAction(label: 'Aceitar'): () =>
              _runAndDismiss(onAccept),
        const CustomSemanticsAction(label: 'Descartar'): () =>
            _runAndDismiss(onDiscard),
      },
      child: Dismissible(
        key: ValueKey(('suggestion', item.id)),
        direction: item.isHeld
            ? DismissDirection.endToStart
            : DismissDirection.horizontal,
        confirmDismiss: (direction) =>
            direction == DismissDirection.startToEnd ? onAccept() : onDiscard(),
        onDismissed: (_) => onDismissed(),
        background: item.isHeld ? discardHint : acceptHint,
        secondaryBackground: item.isHeld ? null : discardHint,
        child: Material(
          color: c.page,
          child: InkWell(
            onTap: onTap,
            child: _TileBody(
              item: item,
              category: category,
              account: account,
              isDiscreet: isDiscreet,
            ),
          ),
        ),
      ),
    );
  }
}

class _TileBody extends StatelessWidget {
  const _TileBody({
    required this.item,
    required this.category,
    required this.account,
    required this.isDiscreet,
  });

  static const _maxInlineScale = 1.3;
  static const _minHeight = 64.0;

  final ReviewItem item;
  final CategoryRow? category;
  final AccountRow? account;
  final bool isDiscreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final meta = text.labelMedium!.copyWith(color: c.textVariant);
    final notice = suggestionNotice(item);
    final isStacked =
        MediaQuery.textScalerOf(context).scale(1) > _maxInlineScale;
    final amount = Text(
      formatBrl(item.amountCents, discreet: isDiscreet),
      style: text.titleSmall,
    );
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.divider)),
      ),
      child: Row(
        children: [
          CategoryBadge(icon: category?.icon, hue: category?.colorHue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.isTransfer ? 'Enviado para ${item.name}' : item.name,
                  style: text.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  [
                    dayMonth(item.date),
                    category?.name ?? 'Escolher categoria',
                    account?.name ?? 'Escolher conta',
                    if (item.installments > 1) '${item.installments}x',
                  ].join(' · '),
                  style: meta,
                ),
                if (notice != null)
                  Text(
                    notice,
                    style: meta.copyWith(
                      color: c.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (isStacked) amount,
              ],
            ),
          ),
          if (!isStacked) ...[const SizedBox(width: 8), amount],
        ],
      ),
    );
  }
}

String? suggestionNotice(ReviewItem item) => item.isHeld
    ? 'Aguardando o recebimento'
    : item.isAlreadyLaunched
    ? 'Parece já lançado'
    : item.mayBeInStatement
    ? 'Pode já estar no extrato'
    : null;

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.icon,
    required this.label,
    required this.color,
    required this.isStart,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isStart;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      color: context.colors.surface1,
      alignment: isStart
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.titleSmall!.copyWith(color: color),
          ),
        ],
      ),
    ),
  );
}
