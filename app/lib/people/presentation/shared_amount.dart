import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

String fullAmountText(int fullCents, {required bool discreet}) =>
    'de ${formatBrl(fullCents.abs(), signed: fullCents > 0, discreet: discreet)}';

class FullAmount extends StatelessWidget {
  const FullAmount({
    required this.fullCents,
    required this.discreet,
    super.key,
  });

  final int fullCents;
  final bool discreet;

  @override
  Widget build(BuildContext context) => Text(
    fullAmountText(fullCents, discreet: discreet),
    style: Theme.of(
      context,
    ).textTheme.labelMedium!.copyWith(color: context.colors.textVariant),
  );
}
