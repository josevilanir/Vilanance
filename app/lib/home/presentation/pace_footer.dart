import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/dates.dart';
import '../../theme/tokens.dart';

class PaceFooter extends StatelessWidget {
  const PaceFooter({
    required this.month,
    required this.projected,
    required this.showPrevious,
    required this.onToggle,
    super.key,
  });

  final YearMonth month;
  final String? projected;
  final bool showPrevious;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) => OverflowBar(
    alignment: projected == null
        ? MainAxisAlignment.end
        : MainAxisAlignment.spaceBetween,
    overflowAlignment: OverflowBarAlignment.end,
    children: [
      if (projected case final value?) _Projection(month, value),
      if (onToggle case final toggle?)
        _PreviousChip(on: showPrevious, onTap: toggle),
    ],
  );
}

class _Projection extends StatelessWidget {
  const _Projection(this.month, this.value);

  final YearMonth month;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nesse ritmo, até ${dayMonth(month.lastDay)}',
          style: text.bodySmall!.copyWith(color: context.colors.textVariant),
        ),
        Text(
          value,
          style: text.titleSmall!.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _PreviousChip extends StatelessWidget {
  const _PreviousChip({required this.on, required this.onTap});

  static const _targetHeight = 44.0;
  static const _height = 36.0;
  static const _radius = BorderRadius.all(Radius.circular(_height / 2));

  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      button: true,
      toggled: on,
      child: InkWell(
        borderRadius: _radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _targetHeight),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: _pill(context, c),
          ),
        ),
      ),
    );
  }

  Widget _pill(BuildContext context, VColors c) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: _height),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: on ? c.primary.withValues(alpha: 0.11) : null,
        border: Border.all(color: on ? c.primary : c.divider),
        borderRadius: _radius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            'vs mês anterior',
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: on ? c.primary : c.textVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    ),
  );
}
