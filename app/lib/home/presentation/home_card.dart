import 'package:flutter/material.dart';

import '../../theme/v_card.dart';

class HomeCard extends StatelessWidget {
  const HomeCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(20),
  });

  static const _margin = EdgeInsets.fromLTRB(20, 12, 20, 0);

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _margin,
    child: VCard(padding: padding, child: child),
  );
}

class HomeCardTitle extends StatelessWidget {
  const HomeCardTitle(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 20, right: 8),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600),
        ),
        ?action,
      ],
    ),
  );
}
