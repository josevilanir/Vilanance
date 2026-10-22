import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../theme/tokens.dart';
import '../application/merchant_rules_service.dart';
import 'rule_form_sheet.dart';
import 'rule_texts.dart';

/// T10 Regras de estabelecimentos: as do usuário (inclusive as aprendidas na
/// conciliação, R7.5) editáveis; as de sistema recolhidas, só leitura.
class RulesScreen extends ConsumerWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(userRulesProvider).value ?? const [];
    final categories =
        ref.watch(allCategoriesProvider).value ?? const <CategoryRow>[];
    final names = {for (final c in categories) c.id: c.name};
    final systemNames = {
      for (final c in categories)
        if (c.systemKey != null) c.systemKey!: c.name,
    };
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Regras de estabelecimentos')),
      body: ListView(
        children: [
          if (rules.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Nenhuma regra sua ainda. Elas nascem quando você muda o nome '
                'ou a categoria de um lançamento e aplica para outros, ou na '
                'conciliação.',
                style: TextStyle(color: c.textVariant),
              ),
            ),
          for (final rule in rules)
            ListTile(
              title: Text(
                ruleSummary(
                  pattern: rule.pattern,
                  matchType: rule.matchType,
                  cleanName: rule.cleanName,
                  categoryName: names[rule.categoryId],
                ),
              ),
              subtitle: rule.origin == RuleOrigin.learned
                  ? const Text('Aprendida na conciliação')
                  : null,
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => showRuleForm(context, rule),
            ),
          ExpansionTile(
            title: Text('Regras do sistema (${systemMerchantRules.length})'),
            subtitle: const Text('Só leitura'),
            children: [
              for (final r in systemMerchantRules)
                ListTile(
                  dense: true,
                  title: Text(
                    ruleSummary(
                      pattern: r.pattern,
                      matchType: r.matchType,
                      cleanName: r.cleanName,
                      categoryName: systemNames[r.category],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
