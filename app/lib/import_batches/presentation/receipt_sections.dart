import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Grupo recolhido: o que está certo e não pede decisão fica a um toque.
class CollapsedGroup extends StatelessWidget {
  const CollapsedGroup({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
    child: ExpansionTile(
      title: Text(title),
      childrenPadding: EdgeInsets.zero,
      children: children,
    ),
  );
}

/// Frase de apoio sob o título, em tom discreto.
class MutedLine extends StatelessWidget {
  const MutedLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(color: context.colors.textVariant),
    ),
  );
}
