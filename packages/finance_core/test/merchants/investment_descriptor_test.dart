import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

SystemCategory? detect(
  String description,
  int amountCents, {
  TransactionType? type,
}) => investmentCategoryFor(
  description,
  type ??
      (amountCents < 0
          ? TransactionType.transferOut
          : TransactionType.transferIn),
  amountCents,
);

void main() {
  group('R15.5 texto de investimento na conta corrente', () {
    for (final description in [
      'Aplicação RDB',
      'Resgate RDB',
      'Aplicação em CDB',
      'Resgate de CDB',
      'RDB Nu Financeira',
      'CDB Banco do Brasil',
      'Aplicação em Nu Reserva',
      'Resgate da Nu Reserva',
      'Nu Reserva',
      'Aplicação na caixinha',
      'Resgate da caixinha do Nubank',
      'Caixinha do Nubank',
      'BB Rende Fácil',
      'Rende Facil',
      'BB Rende Fácil - 06/10 APLICACAO',
      'Aplicação BB Rende Fácil',
      'Resgate Automático - BB Rende Fácil',
    ]) {
      test('R15.5 "$description": o sinal decide o lado', () {
        expect(detect(description, -50000), SystemCategory.investment);
        expect(detect(description, 50000), SystemCategory.investmentWithdrawal);
      });
    }

    for (final type in [TransactionType.purchase, TransactionType.income]) {
      test('R15.5 vale para o tipo ${type.name}', () {
        expect(detect('BB Rende Fácil', -100, type: type), isNotNull);
      });
    }
  });

  group('R15.5 o que não é investimento', () {
    for (final description in [
      'Aplicação de insulfilm',
      'Caixinha dos Professores',
      'Caixinha de Natal',
      'Rendimento da conta',
      'Rendimento BB Rende Fácil',
      'Estorno Aplicação RDB',
      'Compra no débito - CDB LANCHES',
      'Compra com Cartão - 06/10 12:31 RENDE FACIL',
      'Pix - Enviado - 10/10 20:15 NU RESERVA LTDA',
      'Transferência enviada pelo Pix - CAIXINHA DO NUBANK',
      'Transferência recebida pelo Pix - Caixinha dos Professores',
      'CDBX Comércio',
      'Nu Reservas Hotel',
    ]) {
      test('R15.5 "$description" fica fora', () {
        expect(detect(description, -50000), isNull);
        expect(detect(description, 50000), isNull);
      });
    }

    for (final type in [
      TransactionType.iof,
      TransactionType.fee,
      TransactionType.refund,
      TransactionType.billPayment,
      TransactionType.adjustment,
    ]) {
      test('R15.5 o tipo ${type.name} fica fora', () {
        expect(detect('Aplicação RDB', -100, type: type), isNull);
      });
    }
  });

  group('R7.6 lado do investimento', () {
    test('R7.6 saída é aporte e entrada é resgate', () {
      expect(
        investmentSide(TransactionType.transferOut, -1),
        SystemCategory.investment,
      );
      expect(
        investmentSide(TransactionType.transferIn, 1),
        SystemCategory.investmentWithdrawal,
      );
    });

    test('R7.6 estorno é da natureza de gasto', () {
      expect(
        investmentSide(TransactionType.refund, 1),
        SystemCategory.investment,
      );
    });
  });
}
