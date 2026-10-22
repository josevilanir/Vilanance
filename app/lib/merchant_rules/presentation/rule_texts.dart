import 'package:finance_core/finance_core.dart';

String matchTypeLabel(RuleMatchType type) => switch (type) {
  RuleMatchType.contains => 'Contém',
  RuleMatchType.startsWith => 'Começa com',
  RuleMatchType.exact => 'Exato',
};

/// "Contém “UBER” → Uber · Transporte".
String ruleSummary({
  required String pattern,
  required RuleMatchType matchType,
  required String? cleanName,
  required String? categoryName,
}) {
  final target = [?cleanName, ?categoryName].join(' · ');
  return '${matchTypeLabel(matchType)} “$pattern” → $target';
}
