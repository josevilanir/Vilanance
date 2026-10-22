import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  group('§4 Account: dias de fechamento e vencimento', () {
    test('cartão exige os dois dias, de 1 a 31', () {
      expect(hasValidBillingDays(AccountKind.creditCard, 25, 2), isTrue);
      expect(hasValidBillingDays(AccountKind.creditCard, 31, 1), isTrue);
      expect(hasValidBillingDays(AccountKind.creditCard, null, 2), isFalse);
      expect(hasValidBillingDays(AccountKind.creditCard, 25, null), isFalse);
      expect(hasValidBillingDays(AccountKind.creditCard, 0, 2), isFalse);
      expect(hasValidBillingDays(AccountKind.creditCard, 25, 32), isFalse);
    });

    test('conta corrente e Carteira não têm dias', () {
      expect(hasValidBillingDays(AccountKind.checking, null, null), isTrue);
      expect(hasValidBillingDays(AccountKind.wallet, null, null), isTrue);
      expect(hasValidBillingDays(AccountKind.checking, 25, 2), isFalse);
    });
  });

  group('Etapa 2 / T08 total lido da fatura', () {
    test('soma sem o pagamento da fatura; positivo = a pagar', () {
      expect(
        statementReadTotalCents([
          (type: TransactionType.purchase, amountCents: -3750),
          (type: TransactionType.purchase, amountCents: -10000),
          (type: TransactionType.refund, amountCents: 2000),
          (type: TransactionType.billPayment, amountCents: 50000),
        ]),
        11750,
      );
    });

    test('sem lançamentos, zero', () {
      expect(statementReadTotalCents([]), 0);
    });
  });
}
