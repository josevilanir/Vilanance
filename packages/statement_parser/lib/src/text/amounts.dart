final _decimal = RegExp(r'^([+-])?\s*(\d+)(?:[.,](\d{1,2}))?$');

/// Converte texto decimal (`-45.90`, `45,9`, `+1500`) em centavos sem passar
/// por `double`. Devolve nulo se o texto não for um valor válido.
int? parseDecimalCents(String text) {
  final match = _decimal.firstMatch(text.trim());
  if (match == null) return null;
  final units = int.parse(match.group(2)!);
  final fraction = (match.group(3) ?? '0').padRight(2, '0');
  final cents = units * 100 + int.parse(fraction);
  return match.group(1) == '-' ? -cents : cents;
}
