import 'package:finance_core/finance_core.dart';

final _amountPattern = RegExp(
  r'^[+-]?\s*(?:r\$)?\s*[+-]?\s*'
  r'((\d{1,3}(?:\.\d{3})+|\d+)(?:[,.](\d{0,2}))?)$',
);

bool Function(int cents) amountMatcher(String foldedQuery) {
  final match = _amountPattern.firstMatch(foldedQuery);
  if (match == null) return (_) => false;
  final typed = match.group(1)!;
  final reais = match.group(2)!.replaceAll('.', '');
  final fraction = match.group(3);
  final prefix = fraction == null ? reais : '$reais,$fraction';
  return (cents) {
    final amount = formatCents(cents.abs());
    return amount.startsWith(typed) ||
        amount.replaceAll('.', '').startsWith(prefix);
  };
}
