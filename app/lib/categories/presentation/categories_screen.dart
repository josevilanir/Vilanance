import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../budgets/application/budgets_provider.dart';
import '../../budgets/application/tracking_service.dart';
import '../../budgets/presentation/budget_texts.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/category_badge.dart';
import '../application/categories_provider.dart';
import 'category_form_sheet.dart';

/// T09 Categorias: abas Gastos e Entradas; gasto com o interruptor
/// "Acompanhar" (R3.1, R3.4) e o teto ao lado quando houver.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    List<CategoryRow> of(CategoryNature n) =>
        categories.where((c) => c.nature == n).toList();
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Categorias'),
            actions: [
              IconButton(
                tooltip: 'Nova categoria',
                icon: const Icon(Icons.add_rounded),
                onPressed: () => showCategoryForm(
                  context,
                  nature: DefaultTabController.of(context).index == 0
                      ? CategoryNature.expense
                      : CategoryNature.income,
                ),
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Gastos'),
                Tab(text: 'Entradas'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _CategoryList(categories: of(CategoryNature.expense)),
              _CategoryList(categories: of(CategoryNature.income)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryList extends ConsumerWidget {
  const _CategoryList({required this.categories});

  final List<CategoryRow> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(budgetsProvider).value ?? const [];
    final month = YearMonth.of(ref.read(clockProvider)());
    final discreet = ref.watch(discreetModeProvider);
    return ListView(
      children: [
        for (final c in categories)
          _CategoryTile(
            category: c,
            budget: activeBudget(c.id, month, budgets),
            discreet: discreet,
          ),
      ],
    );
  }
}

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({
    required this.category,
    required this.budget,
    required this.discreet,
  });

  final CategoryRow category;
  final Budget? budget;
  final bool discreet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackable = isTrackable(category.systemKey, category.nature);
    final expense = category.nature == CategoryNature.expense;
    final subtitle = switch ((trackable, budget)) {
      (false, _) when expense => 'Não pode ser acompanhada',
      (true, final b?) when category.tracked => budgetDescription(
        b,
        discreet: discreet,
      ),
      (true, _) when category.tracked => 'Acompanhada · sem teto',
      _ => null,
    };
    return ListTile(
      leading: CategoryBadge(icon: category.icon, hue: category.colorHue),
      title: Text(category.name),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: () => showCategoryForm(context, category: category),
      trailing: trackable
          ? Switch(
              value: category.tracked,
              onChanged: (on) => ref
                  .read(trackingServiceProvider)
                  .setTracked(category.id, tracked: on),
            )
          : null,
    );
  }
}
