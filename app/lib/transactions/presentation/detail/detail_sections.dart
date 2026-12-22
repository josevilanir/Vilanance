import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../../l10n/dates.dart';
import '../../../theme/category_badge.dart';
import '../../../theme/components.dart';
import '../../../theme/tokens.dart';
import '../../application/detail_providers.dart';
import 'detail_actions.dart';
import 'detail_row.dart';

/// "EDITÁVEL": nome, categoria e observação sempre; valor, data e conta só
/// em manual não conciliado.
List<Widget> editableSection(TransactionDetail d, DetailActions actions) {
  final row = d.row;
  return [
    const Overline('Editável'),
    DetailRow(
      label: 'Descrição',
      value: row.cleanDescription,
      onTap: actions.editDescription,
    ),
    DetailRow(
      label: 'Categoria',
      value: d.category?.name ?? 'Sem categoria',
      leading: CategoryBadge(
        icon: d.category?.icon,
        hue: d.category?.colorHue,
        size: 32,
      ),
      trailing: const Icon(Icons.expand_more_rounded),
      onTap: actions.editCategory,
    ),
    DetailRow(
      label: 'Observação',
      value: row.note ?? 'Nenhuma',
      onTap: actions.editNote,
    ),
    if (d.coreEditable) ...[
      DetailRow(
        label: 'Valor',
        value: formatBrl(row.amountCents.abs()),
        onTap: actions.editAmount,
      ),
      DetailRow(
        label: 'Data',
        value: fullDate(row.purchaseDate),
        trailing: const Icon(Icons.calendar_month_outlined),
        onTap: actions.editDate,
      ),
      DetailRow(
        label: 'Conta',
        value: d.account?.name ?? '—',
        trailing: const Icon(Icons.expand_more_rounded),
        onTap: actions.changeAccount,
      ),
    ],
  ];
}

/// Somente leitura: o que veio do banco, ou o que ficou travado pela
/// conciliação.
List<Widget> readOnlySection(BuildContext context, TransactionDetail d) {
  final row = d.row;
  final imported = !d.isManual;
  return [
    Overline(
      imported ? 'Do banco · somente leitura' : 'Detalhes · somente leitura',
    ),
    if (imported && row.originalDescription != null)
      DetailRow(label: 'Descrição original', value: row.originalDescription!),
    if (!d.coreEditable) ...[
      DetailRow(label: 'Data da compra', value: fullDate(row.purchaseDate)),
      DetailRow(label: 'Conta', value: d.account?.name ?? '—'),
    ],
    if (row.installmentNumber != null)
      DetailRow(
        label: 'Parcela',
        value: '${row.installmentNumber} de ${row.installmentTotal}',
        trailing: d.installments.length > 1
            ? TextButton(
                onPressed: () => _showInstallments(context, d),
                child: Text('Ver as outras ${d.installments.length - 1}'),
              )
            : null,
      ),
  ];
}

/// "Lançado por você em 12/10" ou o lote de onde veio.
String originLine(TransactionDetail d) {
  if (d.isManual) return 'Lançado por você em ${dayMonth(d.row.createdAt)}';
  final batch = d.batch;
  if (batch == null) return 'Veio do banco';
  final when = batch.confirmedAt ?? batch.createdAt;
  return 'Recebido em ${dayMonth(when)} · ${batch.fileName}';
}

Future<void> _showInstallments(BuildContext context, TransactionDetail d) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final c = context.colors;
        return ListView(
          shrinkWrap: true,
          padding: EdgeInsets.only(
            bottom: 24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            for (final p in d.installments)
              ListTile(
                title: Text(
                  'Parcela ${p.installmentNumber} de ${p.installmentTotal}',
                  style: p.id == d.row.id
                      ? TextStyle(color: c.primary, fontWeight: FontWeight.w600)
                      : null,
                ),
                subtitle: Text(monthTitle(p.competence)),
                trailing: Text(formatBrl(p.amountCents.abs())),
              ),
          ],
        );
      },
    );
