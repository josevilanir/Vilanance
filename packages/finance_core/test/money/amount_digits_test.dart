import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

int typeDigits(List<int> digits, [int cents = 0]) =>
    digits.fold(cents, appendAmountDigit);

void main() {
  test('R9.12 4, 2, 9, 0 entram pelos centavos e viram 4290', () {
    expect(typeDigits([4, 2, 9, 0]), 4290);
  });

  test('R9.12 apagar tira o último dígito', () {
    expect(backspaceAmountDigit(4290), 429);
  });

  test('R9.12 apagar com o valor zerado continua em zero', () {
    expect(backspaceAmountDigit(0), 0);
    expect(backspaceAmountDigit(4), 0);
  });

  test('R9.12 zero à esquerda não conta', () {
    expect(typeDigits([0, 0, 0]), 0);
    expect(typeDigits([0, 0, 7]), 7);
    expect(typeDigits(List.filled(maxAmountDigits, 9), typeDigits([0, 0])),
        99999999999);
  });

  test('R9.12 00 perto do limite só acrescenta o que cabe', () {
    expect(typeDigits([0, 0], 123456789), 12345678900);
    expect(typeDigits([0, 0], 1234567890), 12345678900);
    expect(typeDigits([0, 0], 12345678901), 12345678901);
  });

  test('R9.12 o 12º dígito é ignorado', () {
    expect(maxAmountDigits, 11);
    final full = typeDigits([1, 2, 3, 4, 5, 6, 7, 8, 9, 0, 1]);
    expect(full, 12345678901);
    expect(appendAmountDigit(full, 2), full);
  });

  test('R9.12 dígito fora de 0 a 9 é recusado', () {
    expect(() => appendAmountDigit(42, -1), throwsArgumentError);
    expect(() => appendAmountDigit(42, 10), throwsArgumentError);
  });
}
