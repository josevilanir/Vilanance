import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  CategoryNature of(int cents, TransactionType type) =>
      categoryNatureOf(amountCents: cents, type: type);

  test('R7.6 valor positivo que não é estorno é entrada', () {
    expect(of(500, TransactionType.purchase), CategoryNature.income);
  });

  test('R7.6 estorno é gasto, mesmo positivo', () {
    expect(of(500, TransactionType.refund), CategoryNature.expense);
  });

  test('R7.6 saída é gasto', () {
    expect(of(-500, TransactionType.purchase), CategoryNature.expense);
  });
}
