import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../../l10n/dates.dart';
import '../../../theme/tokens.dart';
import '../../application/detail_providers.dart';
import 'detail_actions.dart';

class ReconciliationBlock extends StatelessWidget {
  const ReconciliationBlock({
    required this.detail,
    required this.actions,
    super.key,
  });

  final TransactionDetail detail;
  final DetailActions actions;

  @override
  Widget build(BuildContext context) {
    final row = detail.row;
    final account = detail.account?.name ?? 'conta';
    final manual = detail.pairedManual;
    final imported = detail.pairedImported;
    final card = detail.account?.kind == AccountKind.creditCard;
    final wallet =
        detail.isManual && detail.account?.kind == AccountKind.wallet;

    final (
      String message,
      Color? tone,
      List<(String, VoidCallback)> buttons,
    ) = switch (row.reconciliationStatus) {
      _ when manual != null => (
        'Lançado por você em ${dayMonth(manual.purchaseDate)} como '
            '${formatBrl(manual.amountCents.abs())} · ${manual.cleanDescription}',
        null,
        [('Separar', actions.separate)],
      ),
      ReconciliationStatus.reconciled when imported != null => (
        'Unido a “${imported.cleanDescription}”, que veio do banco em '
            '${dayMonth(imported.purchaseDate)}',
        null,
        [('Separar', actions.separate)],
      ),
      _ when wallet => (
        'Dinheiro: não será conferido',
        null,
        const <(String, VoidCallback)>[],
      ),
      ReconciliationStatus.awaiting => (
        card
            ? 'Aguardando a fatura do $account'
            : 'Aguardando o extrato do $account',
        null,
        const <(String, VoidCallback)>[],
      ),
      ReconciliationStatus.notFound => (
        card
            ? 'Não apareceu na fatura de ${monthName(row.competence)}'
            : 'Não apareceu no extrato de ${monthName(row.competence)}',
        context.colors.warning,
        [
          ('Manter', actions.keepWaiting),
          ('Mudar conta', actions.changeAccount),
          ('Excluir', actions.delete),
        ],
      ),
      _ => ('', null, const <(String, VoidCallback)>[]),
    };
    if (message.isEmpty) return const SizedBox.shrink();

    final c = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      decoration: BoxDecoration(
        color: c.surface1,
        borderRadius: BorderRadius.circular(VRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: tone,
              fontWeight: tone == null ? null : FontWeight.w600,
            ),
          ),
          if (buttons.isEmpty)
            const SizedBox(height: 8)
          else
            Wrap(
              children: [
                for (final (label, onTap) in buttons)
                  TextButton(onPressed: onTap, child: Text(label)),
              ],
            ),
        ],
      ),
    );
  }
}
