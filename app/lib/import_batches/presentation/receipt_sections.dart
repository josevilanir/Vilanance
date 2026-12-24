import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/batch_confirmation_service.dart';
import 'confirm_parts.dart';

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

class BudgetsSection extends ConsumerWidget {
  const BudgetsSection({required this.title, required this.impacts, super.key});

  final String title;
  final List<BudgetImpact> impacts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (impacts.isEmpty) return const SizedBox.shrink();
    final discreet = ref.watch(discreetModeProvider);
    final names = {
      for (final c in ref.watch(allCategoriesProvider).value ?? <CategoryRow>[])
        c.id: c.name,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title),
        for (final b in impacts)
          BudgetImpactTile(
            impact: b,
            category: names[b.categoryId] ?? '',
            discreet: discreet,
          ),
      ],
    );
  }
}
