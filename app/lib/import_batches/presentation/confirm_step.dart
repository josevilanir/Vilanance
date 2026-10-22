import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../home/application/home_providers.dart';
import '../../settings/application/settings_providers.dart';
import '../../shell/routes.dart';
import '../../theme/components.dart';
import '../application/batch_confirmation_service.dart';
import '../application/receive_service.dart';
import '../application/wizard_providers.dart';
import 'confirm_parts.dart';
import 'wizard_footer.dart';

/// Etapa 5 — Confirmar: o resumo, o impacto nos tetos (R10.8) e o status do
/// mês depois (R12). "Confirmar e fechar período" abre o Início no mês.
class ConfirmStep extends ConsumerStatefulWidget {
  const ConfirmStep({required this.batch, super.key});

  final ImportBatchRow batch;

  @override
  ConsumerState<ConfirmStep> createState() => _ConfirmStepState();
}

class _ConfirmStepState extends ConsumerState<ConfirmStep> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(confirmationSummaryProvider(widget.batch.id));
    final s = summary.value;
    if (s == null) {
      return summary.hasError
          ? Center(
              child: Text('Não consegui montar o resumo: ${summary.error}'),
            )
          : const Center(child: CircularProgressIndicator());
    }
    final discreet = ref.watch(discreetModeProvider);
    final categories = {
      for (final c in ref.watch(allCategoriesProvider).value ?? <CategoryRow>[])
        c.id: c.name,
    };
    final accounts = {
      for (final a in ref.watch(allAccountsProvider).value ?? <AccountRow>[])
        a.id: a,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Confirmar',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              ..._lines(s, discreet),
              if (s.budgets.isNotEmpty) ...[
                const SectionHeader('Impacto nos tetos'),
                for (final b in s.budgets)
                  BudgetImpactTile(
                    impact: b,
                    category: categories[b.categoryId] ?? '',
                    discreet: discreet,
                  ),
              ],
              const SectionHeader('Depois de confirmar'),
              for (final MapEntry(:key, :value) in s.months.entries)
                SummaryLine(monthAfterText(key, value, accounts)),
            ],
          ),
        ),
        WizardFooter(
          secondary: 'Voltar e ajustar',
          onSecondary: () =>
              ref.read(receiveServiceProvider).setStep(widget.batch.id, 4),
          primary: 'Confirmar e fechar período',
          onPrimary: _busy ? null : _confirm,
        ),
      ],
    );
  }

  List<Widget> _lines(ConfirmationSummary s, bool discreet) => [
    SummaryLine('${s.newCount} ${s.newCount == 1 ? 'novo' : 'novos'}'),
    SummaryLine('${s.mergedCount} unidos com lançamentos seus'),
    if (s.adjustments.count > 0)
      SummaryLine(
        '${s.adjustments.count} '
        '${s.adjustments.count == 1 ? 'ajuste' : 'ajustes'} de valor',
        detail:
            '${s.adjustments.totalCents >= 0 ? '+' : '−'} '
            '${formatBrl(s.adjustments.totalCents.abs(), discreet: discreet)}',
      ),
    if (s.addedCount > 0) SummaryLine('${s.addedCount} lançados agora'),
    if (s.discardedCount > 0)
      SummaryLine(
        '${s.discardedCount} '
        '${s.discardedCount == 1 ? 'descartado' : 'descartados'}',
      ),
    if (s.newRules.isNotEmpty)
      SummaryLine(
        '${s.newRules.length} '
        '${s.newRules.length == 1 ? 'regra nova' : 'regras novas'}',
      ),
    if (s.uncategorizedCount > 0)
      SummaryLine('${s.uncategorizedCount} sem categoria vão para “Outros”'),
  ];

  Future<void> _confirm() async {
    setState(() => _busy = true);
    final end = widget.batch.periodEnd!;
    try {
      await ref.read(batchConfirmationServiceProvider).confirm(widget.batch.id);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    ref.read(selectedMonthProvider.notifier).show(YearMonth.of(end));
    context.go(Routes.home);
  }
}
