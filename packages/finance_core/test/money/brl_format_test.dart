import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  group('formatCents', () {
    test('separa milhar com ponto e centavos com vírgula', () {
      expect(formatCents(348290), '3.482,90');
      expect(formatCents(135000), '1.350,00');
      expect(formatCents(123456789), '1.234.567,89');
    });

    test('valores abaixo de um real e zero', () {
      expect(formatCents(0), '0,00');
      expect(formatCents(5), '0,05');
      expect(formatCents(99), '0,99');
    });

    test('negativo leva o sinal na frente', () {
      expect(formatCents(-8000), '-80,00');
    });
  });

  group('formatBrl', () {
    test('prefixa R\$ e mantém o sinal do negativo', () {
      expect(formatBrl(81240), r'R$ 812,40');
      expect(formatBrl(-8000), r'-R$ 80,00');
    });

    test('signed mostra + na entrada e - na saída', () {
      expect(formatBrl(100, signed: true), r'+R$ 1,00');
      expect(formatBrl(-100, signed: true), r'-R$ 1,00');
      expect(formatBrl(0, signed: true), r'R$ 0,00');
    });

    test('R13.5 modo discreto oculta o valor e o sinal', () {
      expect(formatBrl(81240, discreet: true), r'R$ ••••');
      expect(formatBrl(-100, signed: true, discreet: true), r'R$ ••••');
    });
  });
}
