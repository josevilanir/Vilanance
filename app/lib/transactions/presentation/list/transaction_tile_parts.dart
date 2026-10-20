import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../theme/components.dart';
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

/// À esquerda da linha: caixa de seleção, quadrado vazado (transferência) ou
/// o quadrado da categoria.
class TileMarker extends StatelessWidget {
  const TileMarker({
    required this.selectionMode,
    required this.selected,
    required this.transfer,
    required this.hue,
    super.key,
  });

  final bool selectionMode;
  final bool selected;
  final bool transfer;
  final int? hue;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (selectionMode) {
      return Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Icon(
          selected
              ? Icons.check_box_rounded
              : Icons.check_box_outline_blank_rounded,
          color: selected ? c.primary : c.outline,
          size: 20,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: transfer
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                border: Border.all(color: c.textVariant, width: 1.5),
              ),
            )
          : CategorySquare(hue: hue),
    );
  }
}
