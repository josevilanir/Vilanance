import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../budgets/presentation/budget_band_label.dart';
import '../../database/app_database.dart';
import '../../home/application/coverage_text.dart';
import '../../l10n/dates.dart';
import '../../theme/tokens.dart';
import '../application/batch_confirmation_service.dart';

/// Resultado do recebimento, R12: "Outubro: falta a fatura do Nubank Cartão de 26/10 a 31/10"
/// ou "Outubro completo".
String monthAfterText(
  YearMonth month,
  MonthCompleteness completeness,
  Map<String, AccountRow> accounts,
) {
  final name = monthName(month);
  final title = '${name[0].toUpperCase()}${name.substring(1)}';
  return switch (completeness.status) {
    MonthStatus.complete => '$title completo',
    MonthStatus.inProgress => '$title: em andamento',
    MonthStatus.partial =>
      '$title: ${[for (final m in completeness.missing) _lower(missingCoverageText(m, accounts[m.accountId]))].join('; ')}',
  };
}

String _lower(String s) => '${s[0].toLowerCase()}${s.substring(1)}';

/// Um número do resumo ("12 novos").
class SummaryLine extends StatelessWidget {
  const SummaryLine(this.label, {super.key, this.detail});

  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyLarge)),
          if (detail != null)
            Text(
              detail!,
              style: text.bodyMedium!.copyWith(
                color: context.colors.textVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// R10.8: antes → depois de um teto, destacando quem muda de faixa.
class BudgetImpactTile extends StatelessWidget {
  const BudgetImpactTile({
    required this.impact,
    required this.category,
    required this.discreet,
    super.key,
  });

  final BudgetImpact impact;
  final String category;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final before = impact.preview.before;
    final after = impact.preview.after;
    String money(int cents) => formatBrl(cents, discreet: discreet);
    final limit = after.limitCents;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: impact.preview.changesBand ? c.surface1 : null,
        border: Border.all(color: c.divider),
        borderRadius: BorderRadius.circular(VRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$category · ${monthName(impact.month)}',
            style: text.titleSmall,
          ),
          Text(
            '${money(before.spentCents)} → ${money(after.spentCents)}'
            '${limit == null ? '' : ' de ${money(limit)}'}',
          ),
          const SizedBox(height: 4),
          BudgetBandLabel(after),
        ],
      ),
    );
  }
}
