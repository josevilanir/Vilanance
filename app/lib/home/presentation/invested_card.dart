import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../investments/application/investments_providers.dart';
import '../../investments/presentation/goal_ring.dart';
import '../../investments/presentation/unbroken_brl.dart';
import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import 'home_card.dart';

class InvestedCard extends ConsumerWidget {
  const InvestedCard({
    required this.summary,
    required this.discreet,
    super.key,
  });

  final MonthSummary summary;
  final bool discreet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(investmentLedgerProvider);
    final goalCents = ref.watch(
      settingsProvider.select((s) => s.value?.investmentGoalCents),
    );
    if (entries.hasError) return const _ReadFailure();
    final ledger = entries.value;
    if (ledger == null) return const SizedBox.shrink();
    final progress = goalProgress(summary.netInvestedCents, goalCents);
    final hasMoves = ledger.any((e) => sideOf(e) == LedgerSide.investment);
    if (progress == null && !hasMoves) return const SizedBox.shrink();

    final net = unbrokenBrl(summary.netInvestedCents, discreet: discreet);
    return HomeCard(
      padding: EdgeInsets.zero,
      child: _Summary(
        progress: progress,
        discreet: discreet,
        amounts: progress == null || summary.netInvestedCents < 0
            ? '$net em ${monthName(summary.month)}'
            : '$net de ${unbrokenBrl(goalCents!, discreet: discreet)}',
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.progress,
    required this.discreet,
    required this.amounts,
  });

  static const _ringSize = 48.0;
  static const _ringStroke = 6.0;

  final double? progress;
  final bool discreet;
  final String amounts;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final icon = Icon(Icons.savings_outlined, size: 20, color: c.textVariant);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          key: const Key('home-invested'),
          onTap: () => context.push(Routes.investments),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (progress == null)
                      icon
                    else
                      GoalRing(
                        progress: discreet ? null : progress,
                        size: _ringSize,
                        strokeWidth: _ringStroke,
                        child: icon,
                      ),
                    Text(
                      'Investimentos',
                      style: text.titleMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  amounts,
                  style: text.bodyMedium!.copyWith(color: c.textVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadFailure extends StatelessWidget {
  const _ReadFailure();

  @override
  Widget build(BuildContext context) => HomeCard(
    child: Text(
      'Não consegui ler os investimentos.',
      style: Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(color: context.colors.textVariant),
    ),
  );
}
