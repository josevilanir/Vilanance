import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shell/routes.dart';
import '../../theme/animated_money.dart';
import '../../theme/tokens.dart';

class MonthTotals extends StatelessWidget {
  const MonthTotals({required this.summary, required this.discreet, super.key});

  static const _sideBySideMaxScale = 1.3;

  final MonthSummary summary;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final free = summary.freeCents;
    final income = MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          key: const Key('home-income'),
          onTap: () => context.push(Routes.analysisOf(LedgerSide.income)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: _Figure(
              'Entradas',
              summary.incomeCents,
              c.positive,
              signed: true,
              opens: true,
              discreet: discreet,
            ),
          ),
        ),
      ),
    );
    final left = _Figure(
      'Livre no mês',
      free,
      !discreet && free < 0 ? c.danger : c.text,
      discreet: discreet,
    );
    final isLargeText =
        MediaQuery.textScalerOf(context).scale(1) > _sideBySideMaxScale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLargeText) ...[
          income,
          const SizedBox(height: 8),
          left,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: income),
              const SizedBox(width: 12),
              Expanded(child: left),
            ],
          ),
        if (summary.hasInvestment) ...[
          const SizedBox(height: 8),
          _Figure(
            'Investido',
            summary.netInvestedCents,
            c.text,
            discreet: discreet,
          ),
        ],
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(
    this.label,
    this.cents,
    this.color, {
    required this.discreet,
    this.signed = false,
    this.opens = false,
  });

  final String label;
  final int cents;
  final Color color;
  final bool discreet;
  final bool signed;
  final bool opens;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: [
              if (opens)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: context.colors.textVariant,
                  ),
                ),
            ],
          ),
          style: text.bodySmall!.copyWith(color: context.colors.textVariant),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AnimatedMoney(
            cents,
            signed: signed,
            discreet: discreet,
            style: text.headlineSmall!.copyWith(
              fontSize: 18,
              height: 24 / 18,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
