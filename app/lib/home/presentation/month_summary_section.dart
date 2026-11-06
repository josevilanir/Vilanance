import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/dates.dart';
import '../../shell/routes.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/coverage_text.dart';
import '../application/home_providers.dart';

/// T02 item 3: gasto, entradas e saldo do mês (R2.3), com o status R12, o que
/// falta receber (R12.3) e a variação contra o mês anterior (só entre meses
/// completos).
class MonthSummarySection extends StatelessWidget {
  const MonthSummarySection({
    required this.data,
    required this.discreet,
    super.key,
  });

  final HomeData data;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final summary = data.summary;
    final muted = text.bodyMedium!.copyWith(color: c.textVariant);
    final change = data.changePercent;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Gastos em ${monthName(data.month)}', style: muted),
              ),
              MonthStatusTag(data.completeness.status),
            ],
          ),
          MoneyDisplay(
            cents: summary.spentCents,
            style: text.displayMedium!,
            discreet: discreet,
          ),
          if (change != null)
            Text(
              '${change >= 0 ? '+' : ''}$change% vs '
              '${monthName(data.month.previous)}',
              style: muted,
            ),
          for (final missing in data.completeness.missing)
            _MissingCoverageLine(
              missingCoverageText(missing, data.accounts[missing.accountId]),
            ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Figure('Entradas', summary.incomeCents, discreet),
              ),
              Expanded(child: _Figure('Saldo', summary.balanceCents, discreet)),
            ],
          ),
        ],
      ),
    );
  }
}

/// R12.3: o que falta, com o atalho para receber (T05).
class _MissingCoverageLine extends StatelessWidget {
  const _MissingCoverageLine(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: context.colors.warning),
          ),
        ),
        TextButton(
          onPressed: () => context.push(Routes.receipt),
          child: const Text('Receber'),
        ),
      ],
    ),
  );
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.cents, this.discreet);

  final String label;
  final int cents;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelMedium!.copyWith(color: c.textVariant)),
        Text(
          formatBrl(cents, signed: true, discreet: discreet),
          style: text.headlineSmall!.copyWith(
            color: cents > 0 ? c.positive : (cents < 0 ? c.danger : c.text),
          ),
        ),
      ],
    );
  }
}

/// R12.4: Em andamento · Parcial · Completo.
class MonthStatusTag extends StatelessWidget {
  const MonthStatusTag(this.status, {super.key});

  final MonthStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (label, color) = switch (status) {
      MonthStatus.inProgress => ('Em andamento', c.textVariant),
      MonthStatus.partial => ('Parcial', c.warning),
      MonthStatus.complete => ('Completo', c.positive),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(VRadius.control),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium!.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
