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
