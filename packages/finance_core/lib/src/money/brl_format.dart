/// Formato brasileiro de dinheiro, sem `intl`: os valores já são `int` em
/// centavos, e o formato é fixo (`3.482,90`).
library;

/// R13.5: o que o modo discreto mostra no lugar dos dígitos.
const String maskedDigits = '••••';

/// `348290` → `3.482,90`. Negativo leva `-` na frente.
String formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  final reais = (abs ~/ 100).toString();
  final centavos = (abs % 100).toString().padLeft(2, '0');
  final grouped = StringBuffer();
  for (var i = 0; i < reais.length; i++) {
    if (i > 0 && (reais.length - i) % 3 == 0) grouped.write('.');
    grouped.write(reais[i]);
  }
  return '$sign$grouped,$centavos';
}

/// `81240` → `R$ 812,40`; `-8000` → `-R$ 80,00`.
///
/// [signed] escreve `+` também na entrada. [discreet] (R13.5) esconde valor e
/// sinal: `R$ ••••`.
String formatBrl(int cents, {bool signed = false, bool discreet = false}) {
  if (discreet) return 'R\$ $maskedDigits';
  final sign = cents < 0 ? '-' : (signed && cents > 0 ? '+' : '');
  return '${sign}R\$ ${formatCents(cents.abs())}';
}

/// Teto percentual (R10.2) em centésimos de ponto: `1250` → `12,5%`.
String formatBasisPoints(int basisPoints) {
  final whole = basisPoints ~/ 100;
  final fraction = (basisPoints % 100).toString().padLeft(2, '0');
  final trimmed = fraction.replaceFirst(RegExp(r'0+$'), '');
  return trimmed.isEmpty ? '$whole%' : '$whole,$trimmed%';
}

/// O inverso de [formatBasisPoints] para o que se digita (`12,5` ou `12.5`,
/// até duas casas). Nulo se não for um percentual.
int? parseBasisPoints(String text) {
  final match = RegExp(r'^(\d+)(?:[,.](\d{1,2}))?$').firstMatch(text.trim());
  if (match == null) return null;
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  return int.parse(match.group(1)!) * 100 + int.parse(fraction);
}
