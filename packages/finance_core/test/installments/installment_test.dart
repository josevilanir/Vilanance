import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  group('R8.1 parseInstallment', () {
    final cases = <String, (int, int, String)>{
      'Magazineluiza - Parcela 3/10': (3, 10, 'Magazineluiza'),
      'LOJA X PARC 02/10': (2, 10, 'LOJA X'),
      'MAGALU 01/10': (1, 10, 'MAGALU'),
      'MAGAZINELUIZA*3/10': (3, 10, 'MAGAZINELUIZA*'),
      'Parcela 2/10': (2, 10, ''),
      'Netshoes 1 / 3': (1, 3, 'Netshoes'),
    };

    cases.forEach((input, expected) {
      test(input, () {
        final match = parseInstallment(input);
        expect(match, isNotNull);
        expect(match!.installment, Installment(expected.$1, expected.$2));
        expect(match.descriptionWithoutMarker, expected.$3);
      });
    });

    test('marcador no meio do texto não conta', () {
      expect(parseInstallment('PARC 02/10 LOJA X'), isNull);
    });

    test('ignora frações impossíveis (11/10, 0/3, 1/1)', () {
      expect(parseInstallment('LOJA 11/10'), isNull);
      expect(parseInstallment('LOJA 0/3'), isNull);
      expect(parseInstallment('LOJA 1/1'), isNull);
    });

    test('ignora data no formato dd/mm/aaaa', () {
      expect(parseInstallment('Compra 12/10/2026'), isNull);
    });
  });

  group('R1 competenceOf', () {
    test('R1.1 usa o mês da data da compra', () {
      expect(competenceOf(DateTime.utc(2026, 10, 28)), YearMonth(2026, 10));
    });

    test('R1.3 parcela n cai em compra + (n − 1) meses', () {
      final purchase = DateTime.utc(2026, 10, 15);
      expect(
        competenceOf(purchase, installment: Installment(1, 10)),
        YearMonth(2026, 10),
      );
      expect(
        competenceOf(purchase, installment: Installment(3, 10)),
        YearMonth(2026, 12),
      );
      expect(
        competenceOf(purchase, installment: Installment(10, 10)),
        YearMonth(2027, 7),
      );
    });

    test('R1.3 compra no dia 31 não pula mês curto', () {
      final purchase = DateTime.utc(2026, 1, 31);
      expect(
        competenceOf(purchase, installment: Installment(2, 3)),
        YearMonth(2026, 2),
      );
    });
  });
}
