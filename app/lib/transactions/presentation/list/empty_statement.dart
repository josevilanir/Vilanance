import 'package:flutter/material.dart';

import '../../../theme/tokens.dart';

class EmptyStatement extends StatelessWidget {
  const EmptyStatement({required this.isFiltered, super.key});

  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium!.copyWith(color: context.colors.textVariant);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        32,
        24,
        32,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: isFiltered
            ? [
                Text(
                  'Nada com esses filtros',
                  textAlign: TextAlign.center,
                  style: text.titleSmall,
                ),
                Text(
                  'Tire algum filtro para ver mais lançamentos.',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ]
            : [
                Text(
                  'Nenhum lançamento neste mês.',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ],
      ),
    );
  }
}
