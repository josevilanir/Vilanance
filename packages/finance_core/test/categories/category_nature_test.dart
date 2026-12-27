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

  test('R15.1 só as duas categorias de investimento são investimento', () {
    expect(SystemCategory.values.where((c) => c.isInvestment).toSet(), {
      SystemCategory.investment,
      SystemCategory.investmentWithdrawal,
    });
  });

  test('R15.1 aporte é de gasto e resgate é de entrada', () {
    expect(SystemCategory.investment.label, 'Investimento');
    expect(SystemCategory.investment.nature, CategoryNature.expense);
    expect(
      SystemCategory.investmentWithdrawal.label,
      'Resgate de investimento',
    );
    expect(SystemCategory.investmentWithdrawal.nature, CategoryNature.income);
  });
}
