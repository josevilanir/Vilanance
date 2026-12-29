import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/dates.dart';
import '../../people/presentation/balance_text.dart';
import '../../theme/tokens.dart';

String? paceDifferenceText(
  YearMonth month,
  List<int> curve,
  List<int> previousCurve, {
  required bool discreet,
}) {
  final difference = paceDifference(curve, previousCurve);
  if (difference == null || discreet) return null;
  final before = monthName(month.previous);
  final until = 'até o dia ${difference.day}';
  if (difference.cents == 0) return 'Igual a $before $until';
  final side = difference.cents < 0 ? 'a menos' : 'a mais';
  return '${moneyText(difference.cents.abs(), discreet: false)} $side que em $before $until';
}

class PaceLegend extends StatelessWidget {
  const PaceLegend({required this.month, required this.difference, super.key});

  final YearMonth month;
  final String? difference;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: c.textVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          key: const Key('pace-legend'),
          spacing: 16,
          runSpacing: 4,
          children: [
            _Mark(c.primary, monthName(month), style),
            _Mark(c.comparison, monthName(month.previous), style),
          ],
        ),
        if (difference case final text?) ...[
          const SizedBox(height: 4),
          Text(
            text,
            key: const Key('pace-difference'),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.color, this.label, this.style);

  static const _width = 16.0;
  static const _height = 4.0;

  final Color color;
  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(_height / 2),
        ),
        child: const SizedBox(width: _width, height: _height),
      ),
      const SizedBox(width: 6),
      Text(label, style: style),
    ],
  );
}
