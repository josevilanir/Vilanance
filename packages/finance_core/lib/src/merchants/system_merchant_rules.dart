import 'package:meta/meta.dart';

import '../categories/system_category.dart';
import 'merchant_rule.dart';

/// Regra de sistema (só leitura em T10). A categoria é a chave estável da §6;
/// o app troca pela id da categoria no banco com [toMerchantRules].
@immutable
class SystemMerchantRule {
  const SystemMerchantRule(
    this.pattern,
    this.cleanName,
    this.category, {
    this.matchType = RuleMatchType.contains,
    this.priority = 0,
  });

  final String pattern;
  final String cleanName;
  final SystemCategory category;
  final RuleMatchType matchType;
  final int priority;
}

/// Regras de sistema da v0.1. Prioridade maior desempata padrões que se
/// sobrepõem (`UBER EATS` antes de `UBER`).
const systemMerchantRules = [
  SystemMerchantRule('IFOOD', 'iFood', SystemCategory.restaurants),
  SystemMerchantRule('RAPPI', 'Rappi', SystemCategory.restaurants),
  SystemMerchantRule(
    'UBER EATS',
    'Uber Eats',
    SystemCategory.restaurants,
    priority: 10,
  ),
  SystemMerchantRule('UBER', 'Uber', SystemCategory.transport),
  SystemMerchantRule('99APP', '99', SystemCategory.transport),
  SystemMerchantRule('99 TAXI', '99', SystemCategory.transport),
  SystemMerchantRule('SHELL', 'Shell', SystemCategory.transport),
  SystemMerchantRule('IPIRANGA', 'Ipiranga', SystemCategory.transport),
  SystemMerchantRule('NETFLIX', 'Netflix', SystemCategory.subscriptions),
  SystemMerchantRule('SPOTIFY', 'Spotify', SystemCategory.subscriptions),
  SystemMerchantRule(
    'AMAZON PRIME',
    'Amazon Prime',
    SystemCategory.subscriptions,
    priority: 10,
  ),
  SystemMerchantRule('AMAZON', 'Amazon', SystemCategory.shopping),
  SystemMerchantRule('MERCADOLIVRE', 'Mercado Livre', SystemCategory.shopping),
  SystemMerchantRule(
    'MAGAZINELUIZA',
    'Magazine Luiza',
    SystemCategory.shopping,
  ),
  SystemMerchantRule('MAGALU', 'Magazine Luiza', SystemCategory.shopping),
  SystemMerchantRule('CINEMARK', 'Cinemark', SystemCategory.leisure),
  SystemMerchantRule('CINEPOLIS', 'Cinépolis', SystemCategory.leisure),
  SystemMerchantRule('AMERICANAS', 'Americanas', SystemCategory.shopping),
  SystemMerchantRule('CENTAURO', 'Centauro', SystemCategory.shopping),
  SystemMerchantRule(
    'LIVRARIA LEITURA',
    'Livraria Leitura',
    SystemCategory.shopping,
  ),
  SystemMerchantRule('DROGASIL', 'Drogasil', SystemCategory.health),
  SystemMerchantRule('DROGA RAIA', 'Droga Raia', SystemCategory.health),
  SystemMerchantRule('CARREFOUR', 'Carrefour', SystemCategory.groceries),
  SystemMerchantRule('ASSAI', 'Assaí', SystemCategory.groceries),
  SystemMerchantRule('ATACADAO', 'Atacadão', SystemCategory.groceries),
  SystemMerchantRule(
    'IOF',
    'IOF',
    SystemCategory.feesAndInterest,
    matchType: RuleMatchType.startsWith,
  ),
  SystemMerchantRule(
    'ANUIDADE',
    'Anuidade',
    SystemCategory.feesAndInterest,
    matchType: RuleMatchType.startsWith,
  ),
];

/// Converte as regras de sistema para [MerchantRule], com a id que a categoria
/// tem no banco.
List<MerchantRule> toMerchantRules(
  List<SystemMerchantRule> rules,
  String Function(SystemCategory) categoryIdOf,
) => [
  for (var i = 0; i < rules.length; i++)
    MerchantRule(
      id: 'system-rule-$i',
      pattern: rules[i].pattern,
      matchType: rules[i].matchType,
      origin: RuleOrigin.system,
      createdAt: DateTime.utc(2026),
      cleanName: rules[i].cleanName,
      categoryId: categoryIdOf(rules[i].category),
      priority: rules[i].priority,
    ),
];
