import 'package:meta/meta.dart';

import 'merchant_normalizer.dart';

enum RuleMatchType { exact, contains, startsWith }

/// Quem criou a regra. [learned] é a regra criada pela conciliação (R7.5),
/// mostrada como "Aprendida na conciliação" em T10; vale como regra do usuário.
enum RuleOrigin { user, learned, system }

/// Associação entre um estabelecimento e um nome limpo e/ou categoria (§4).
@immutable
class MerchantRule {
  const MerchantRule({
    required this.id,
    required this.pattern,
    required this.matchType,
    required this.origin,
    required this.createdAt,
    this.cleanName,
    this.categoryId,
    this.priority = 0,
  });

  final String id;
  final String pattern;
  final RuleMatchType matchType;
  final RuleOrigin origin;
  final DateTime createdAt;
  final String? cleanName;
  final String? categoryId;
  final int priority;

  /// R7.3: regras do usuário (inclusive as aprendidas) vencem as de sistema.
  bool get isUserLevel => origin != RuleOrigin.system;

  /// Compara com a descrição normalizada inteira e com o núcleo do
  /// estabelecimento (sem adquirente, parcela e cidade).
  bool matches(String description) {
    final target = normalizeDescription(pattern);
    if (target.isEmpty) return false;
    final full = normalizeDescription(description);
    final core = merchantCore(description);
    return _matchesText(full, target) || _matchesText(core, target);
  }

  bool _matchesText(String text, String target) => switch (matchType) {
    RuleMatchType.exact => text == target,
    RuleMatchType.contains => text.contains(target),
    RuleMatchType.startsWith => text.startsWith(target),
  };
}

/// Nome limpo e categoria sugeridos para uma descrição.
@immutable
class MerchantResolution {
  const MerchantResolution({
    required this.cleanName,
    this.categoryId,
    this.categoryRuleId,
  });

  final String cleanName;

  /// Nulo = sem categoria (R7.1); ao confirmar o lote vira "Outros" (R7.4).
  final String? categoryId;

  /// Regra que deu a categoria, para o detalhe e para auditoria.
  final String? categoryRuleId;
}

/// R6.2 + R7.1: nome limpo e categoria sugeridos para [description].
///
/// Nome: regra do usuário → pipeline de normalização → regra de sistema →
/// Title Case. Categoria: regra do usuário → regra de sistema → nenhuma.
/// Uma regra que só define um dos dois deixa o outro seguir a ordem.
MerchantResolution resolveMerchant(
  String description,
  Iterable<MerchantRule> rules,
) {
  final ordered = _byPrecedence(rules).where((r) => r.matches(description));
  String? name;
  String? categoryId;
  String? categoryRuleId;
  for (final rule in ordered) {
    name ??= rule.cleanName;
    if (categoryId == null && rule.categoryId != null) {
      categoryId = rule.categoryId;
      categoryRuleId = rule.id;
    }
    if (name != null && categoryId != null) break;
  }
  return MerchantResolution(
    cleanName: name ?? _fallbackName(description),
    categoryId: categoryId,
    categoryRuleId: categoryRuleId,
  );
}

String _fallbackName(String description) {
  final core = merchantCore(description);
  return core.isEmpty ? description.trim() : toTitleCase(core);
}

/// Usuário antes de sistema; dentro de cada grupo, maior prioridade e depois a
/// regra mais nova.
List<MerchantRule> _byPrecedence(Iterable<MerchantRule> rules) =>
    rules.toList()..sort((a, b) {
      if (a.isUserLevel != b.isUserLevel) return a.isUserLevel ? -1 : 1;
      if (a.priority != b.priority) return b.priority - a.priority;
      return b.createdAt.compareTo(a.createdAt);
    });
