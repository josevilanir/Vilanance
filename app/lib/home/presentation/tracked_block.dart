import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shell/routes.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';
import 'tracked_row.dart';

/// T02 item 4: o bloco principal durante o mês (R10.4).
class TrackedBlock extends StatelessWidget {
  const TrackedBlock({required this.data, required this.discreet, super.key});

  final HomeData data;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final tracked = data.tracked;
    final muted = text.bodyMedium!.copyWith(color: c.textVariant);

    final children = <Widget>[
      SectionHeader(
        'Acompanhados',
        action: TextButton(
          onPressed: () => context.push(Routes.budgets),
          child: const Text('Gerenciar'),
        ),
      ),
    ];

    if (!data.hasTracked) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Escolha as categorias que você quer controlar durante o mês.',
                style: muted,
              ),
              TextButton(
                onPressed: () => context.push(Routes.budgets),
                child: const Text('Escolher o que acompanhar'),
              ),
            ],
          ),
        ),
      );
      return Column(children: children);
    }

    final total = tracked.limitCents > 0
        ? '${formatBrl(tracked.spentCents, discreet: discreet)} de '
              '${formatBrl(tracked.limitCents, discreet: discreet)}'
        : formatBrl(tracked.spentCents, discreet: discreet);
    children
      ..add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(total, style: text.headlineSmall),
        ),
      )
      ..addAll([
        for (final line in tracked.lines)
          TrackedRow(
            key: ValueKey((line.categoryId, data.month)),
            line: line,
            category: data.categories[line.categoryId]!,
            month: data.month,
            discreet: discreet,
          ),
      ]);

    if (tracked.spentCents == 0) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            'Nenhum gasto acompanhado ainda. Toque em + Lançar quando gastar.',
            style: muted,
          ),
        ),
      );
    }
    if (tracked.awaitingCount > 0) {
      final n = tracked.awaitingCount;
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            n == 1
                ? '1 lançamento aguardando fatura'
                : '$n lançamentos aguardando fatura',
            style: text.bodySmall!.copyWith(color: c.textVariant),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}
