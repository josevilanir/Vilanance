import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  group('§5.2 categoria pelo tipo, quando nenhuma regra deu', () {
    test('IOF, juros e tarifas vão para Tarifas e Juros', () {
      expect(
        categoryForType(TransactionType.iof),
        SystemCategory.feesAndInterest,
      );
      expect(
        categoryForType(TransactionType.fee),
        SystemCategory.feesAndInterest,
      );
    });

    test('Pix/TED para terceiros vai para Transferências', () {
      expect(
        categoryForType(TransactionType.transferOut),
        SystemCategory.transfers,
      );
    });

    test('compra fica sem categoria até a revisão', () {
      expect(categoryForType(TransactionType.purchase), isNull);
    });
  });

  group('R7.4 sem categoria ao confirmar', () {
    test('gasto vai para Outros', () {
      expect(
        uncategorizedFallback(TransactionType.purchase),
        SystemCategory.other,
      );
      expect(
        uncategorizedFallback(TransactionType.refund),
        SystemCategory.other,
      );
    });

    test('entrada vai para Outras Entradas', () {
      expect(
        uncategorizedFallback(TransactionType.income),
        SystemCategory.otherIncome,
      );
      expect(
        uncategorizedFallback(TransactionType.transferIn),
        SystemCategory.otherIncome,
      );
    });
  });
}
