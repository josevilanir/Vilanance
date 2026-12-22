import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../theme/category_badge.dart';
import '../../../theme/tokens.dart';
import '../../application/transaction_filter.dart';

/// Etiquetas da meta de uma linha da T03: parcela, Manual (R9.6, só enquanto
/// não conciliado), Aguardando fatura, Não encontrado e Entre contas.
List<TextSpan> transactionTags(
  TransactionRow row,
  ReconciliationFilter? state,
  TextStyle base,
  VColors c,
) {
  final tag = base.copyWith(fontWeight: FontWeight.w600);
  TextSpan span(String text, Color color) => TextSpan(
    text: text,
    style: tag.copyWith(color: color),
  );
  return [
    if (row.installmentNumber != null)
      span('${row.installmentNumber}/${row.installmentTotal}', c.textVariant),
    if (row.origin == TransactionOrigin.manual &&
        state != ReconciliationFilter.reconciled)
      span('Manual', c.primary),
    if (state == ReconciliationFilter.awaiting)
      span('Aguardando fatura', c.textVariant),
    if (state == ReconciliationFilter.notFound)
      span('Não encontrado', c.warning),
    if (row.ownTransfer) span('Entre contas', c.textVariant),
  ];
}

class TileMarker extends StatelessWidget {
  const TileMarker({
    required this.selectionMode,
    required this.selected,
    required this.transfer,
    required this.category,
    super.key,
  });

  static const _size = 40.0;

  final bool selectionMode;
  final bool selected;
  final bool transfer;
  final CategoryRow? category;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: SizedBox.square(dimension: _size, child: _mark(context.colors)),
  );

  Widget _mark(VColors c) {
    if (selectionMode) {
      return Icon(
        selected
            ? Icons.check_box_rounded
            : Icons.check_box_outline_blank_rounded,
        color: selected ? c.primary : c.outline,
        size: 24,
      );
    }
    if (transfer) {
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: c.outline),
          borderRadius: BorderRadius.circular(_size * 0.35),
        ),
        child: Icon(Icons.swap_horiz_rounded, size: 20, color: c.textVariant),
      );
    }
    return CategoryBadge(icon: category?.icon, hue: category?.colorHue);
  }
}
