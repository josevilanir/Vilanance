import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_provider.dart';
import '../../theme/components.dart';
import '../../theme/money_input.dart';
import '../../theme/tokens.dart';
import '../application/onboarding_controller.dart';
import 'intro_steps.dart';

/// T01 passo 4: "O que você quer acompanhar?" R3.1–R3.3 e R10.3.
class TrackingStep extends ConsumerWidget {
  const TrackingStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final draft = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final trackable = categories.where(
      (c) => isTrackable(c.systemKey, c.nature),
    );
    final tracked =
        draft.tracked ??
        {
          for (final c in trackable)
            if (c.tracked) c.id,
        };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StepHeading(
          'O que você quer acompanhar?',
          'As categorias ligadas aparecem em destaque no "+ Lançar" e podem '
              'ter um teto por mês. O teto é opcional.',
        ),
        for (final category in trackable) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: CategorySquare(hue: category.colorHue),
            title: Text(category.name),
            value: tracked.contains(category.id),
            onChanged: (on) => controller.setTracked(
              category.id,
              tracked: on,
              current: tracked,
            ),
          ),
          if (tracked.contains(category.id))
            Padding(
              padding: const EdgeInsets.only(left: 56, bottom: 8),
              child: MoneyField(
                key: Key('teto-${category.name}'),
                cents: draft.budgets[category.id],
                label: 'Teto por mês (opcional)',
                onChanged: (cents) => controller.setBudget(category.id, cents),
              ),
            ),
        ],
        const SizedBox(height: 24),
        MoneyField(
          key: const Key('renda-referencia'),
          cents: draft.referenceIncomeCents,
          label: 'Renda de referência (opcional)',
          onChanged: controller.setReferenceIncome,
        ),
        const SizedBox(height: 4),
        Text(
          'Base para tetos em %, enquanto as entradas do mês não chegam com o '
          'extrato.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall!.copyWith(color: context.colors.textVariant),
        ),
      ],
    );
  }
}
