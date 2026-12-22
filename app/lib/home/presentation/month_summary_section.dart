import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../../theme/v_card.dart';
import '../application/coverage_text.dart';
import '../application/home_providers.dart';
import 'month_totals.dart';
import 'pace_section.dart';

/// T02 item 3: gasto, entradas e saldo do mês (R2.3), com o status R12, o que
/// falta receber (R12.3) e a variação contra o mês anterior (só entre meses
/// completos).
class MonthSummarySection extends ConsumerWidget {
  const MonthSummarySection({
    required this.data,
    required this.discreet,
    super.key,
  });

  final HomeData data;
  final bool discreet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final summary = data.summary;
    final muted = text.bodyMedium!.copyWith(color: context.colors.textVariant);
    final change = data.changePercent;
    final status = switch (data.completeness.status) {
      MonthStatus.inProgress => 'em andamento',
      MonthStatus.partial => 'parcial',
      MonthStatus.complete => 'completo',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: VCard(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Gastos em ${monthName(data.month)} · $status', style: muted),
            const SizedBox(height: 2),
            _SpentValue(
              formatBrl(summary.spentCents, discreet: discreet),
              onDoubleTap: () => ref.read(toggleDiscreetModeProvider)(),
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
            const SizedBox(height: 14),
            MonthTotals(summary: summary, discreet: discreet),
            const SizedBox(height: 14),
            PaceSection(
              key: ValueKey(data.month),
              month: data.month,
              pace: data.pace,
              discreet: discreet,
            ),
          ],
        ),
      ),
    );
  }
}

class _SpentValue extends StatelessWidget {
  const _SpentValue(this.value, {required this.onDoubleTap});

  final String value;
  final VoidCallback onDoubleTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const Key('hero-spent'),
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onDoubleTap: onDoubleTap,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        value,
        style: Theme.of(context).textTheme.displayMedium!.copyWith(
          fontSize: 40,
          height: 48 / 40,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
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
