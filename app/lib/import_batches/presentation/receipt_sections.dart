import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../application/batch_confirmation_service.dart';

/// "87 lidos · 12 unidos aos seus lançamentos · 3 novos": o que o arquivo
/// trouxe, numa linha só.
String receiptHeadline({
  required int read,
  required ConfirmationSummary summary,
}) {
  String plural(int n, String one, String many) => n == 1 ? one : many;
  return [
    '$read ${plural(read, 'lido', 'lidos')}',
    if (summary.mergedCount > 0)
      '${summary.mergedCount} ${plural(summary.mergedCount, 'unido', 'unidos')} '
          'aos seus lançamentos',
    '${summary.newCount} ${plural(summary.newCount, 'novo', 'novos')}',
  ].join(' · ');
}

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
