import 'package:flutter/material.dart';

import '../../../months/presentation/month_selector.dart';
import '../../../theme/tokens.dart';

class StatementAppBar extends StatelessWidget implements PreferredSizeWidget {
  const StatementAppBar({required this.isStacked, super.key});

  static const _oneLineWidth = 320.0;

  static bool stacksIn(BuildContext context) =>
      MediaQuery.sizeOf(context).width <
      _oneLineWidth * MediaQuery.textScalerOf(context).scale(1);

  final bool isStacked;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    centerTitle: false,
    title: const Text('Extrato'),
    actions: isStacked
        ? null
        : const [
            Padding(
              padding: EdgeInsets.only(right: 8),
              child: StatementMonth(),
            ),
          ],
  );
}

class StatementMonth extends StatelessWidget {
  const StatementMonth({super.key});

  @override
  Widget build(BuildContext context) => MonthSelector(
    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: context.colors.text,
      fontWeight: FontWeight.w500,
    ),
  );
}
