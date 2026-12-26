import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/animated_money.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';
import 'home_card.dart';
import 'month_totals.dart';
import 'pace_section.dart';
import 'shared_total_line.dart';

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

    return HomeCard(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Gastos em ${monthName(data.month)} · $status', style: muted),
          const SizedBox(height: 2),
          _SpentValue(
            summary.spentCents,
            discreet: discreet,
            onDoubleTap: () => ref.read(toggleDiscreetModeProvider)(),
          ),
          SharedTotalLine(summary: summary, discreet: discreet),
          if (change != null)
            Text(
              '${change >= 0 ? '+' : ''}$change% vs '
              '${monthName(data.month.previous)}',
              style: muted,
            ),
          const SizedBox(height: 14),
          MonthTotals(
            key: const ValueKey('month-totals'),
            summary: summary,
            discreet: discreet,
          ),
          const SizedBox(height: 14),
          PaceSection(
            key: ValueKey(data.month),
            month: data.month,
            pace: data.pace,
            discreet: discreet,
          ),
        ],
      ),
    );
  }
}

class _SpentValue extends StatelessWidget {
  const _SpentValue(
    this.cents, {
    required this.discreet,
    required this.onDoubleTap,
  });

  final int cents;
  final bool discreet;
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
      child: AnimatedMoney(
        cents,
        discreet: discreet,
        style: Theme.of(context).textTheme.displayMedium!.copyWith(
          fontSize: 40,
          height: 48 / 40,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
