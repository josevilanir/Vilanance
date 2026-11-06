import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shell/routes.dart';
import '../../theme/category_color.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';

/// T02 item 6: barra empilhada do mês inteiro e lista das cinco maiores
/// categorias; as acompanhadas levam o rótulo "Acompanhada". Toque abre T03
/// filtrada; "Ver todas" abre T03 no mês.
class CategoryBreakdown extends StatelessWidget {
  const CategoryBreakdown({
    required this.data,
    required this.discreet,
    super.key,
  });

  static const _limit = 5;

  final HomeData data;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final total = data.summary.spentCents;
    final brightness = Theme.of(context).brightness;
    final entries =
        data.summary.spentByCategory.entries.where((e) => e.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isEmpty || total <= 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Por categoria',
          action: entries.length > _limit
              ? TextButton(
                  onPressed: () =>
                      context.go(Routes.transactionsInMonth(data.month)),
                  child: const Text('Ver todas'),
                )
              : null,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                for (final (i, e) in entries.indexed)
                  Expanded(
                    flex: e.value,
                    child: Container(
                      margin: EdgeInsets.only(
                        right: i == entries.length - 1 ? 0 : 2,
                      ),
                      color: categoryColor(
                        data.categories[e.key]?.colorHue,
                        brightness,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (final e in entries.take(_limit))
          InkWell(
            onTap: e.key == null
                ? null
                : () => context.go(
                    Routes.transactionsInCategory(e.key!, data.month),
                  ),
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    CategorySquare(hue: data.categories[e.key]?.colorHue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: data.categories[e.key]?.name ?? 'Sem categoria',
                          children: [
                            if (data.categories[e.key]?.tracked ?? false)
                              TextSpan(
                                text: '  Acompanhada',
                                style: text.labelSmall!.copyWith(
                                  color: c.primary,
                                ),
                              ),
                          ],
                        ),
                        style: text.bodyMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${(e.value * 100 / total).round()}%',
                        textAlign: TextAlign.end,
                        style: text.bodySmall!.copyWith(color: c.textVariant),
                      ),
                    ),
                    SizedBox(
                      width: 104,
                      child: Text(
                        formatBrl(e.value, discreet: discreet),
                        textAlign: TextAlign.end,
                        style: text.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
