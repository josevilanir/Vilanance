import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

const nubankPix =
    'Transferência enviada pelo Pix - FULANO DE TAL - •••.123.456-•• - '
    'NU PAGAMENTOS - IP (0260) Agência: 1 Conta: 2-2';
const bbPix = 'PIX - ENVIADO - 05/10 12:30 FULANO DE TAL';

String label(
  String clean, {
  String? original,
  TransactionType type = TransactionType.purchase,
}) => shareableDescription(
  clean: clean,
  original: original,
  type: type,
  categoryNames: const ['Saúde', 'Mercado do Bairro'],
);

String automatic(String original) =>
    resolveMerchant(original, const []).cleanName;

void main() {
  test('R19.9 o nome da loja sai como está', () {
    expect(label('Bar do Zé', original: 'PAG*BARDOZE'), 'Bar do Zé');
    expect(label('Padaria', original: 'PADARIA SAO JOSE'), 'Padaria');
    expect(label('Presente da mãe'), 'Presente da mãe');
    expect(label('Posto 1000'), 'Posto 1000');
  });

  test('R19.9 boleto com o texto do banco não leva o favorecido', () {
    const original = 'Pagamento de boleto efetuado - MARIA SOUZA';
    expect(label(automatic(original), original: original), 'Boleto');
    expect(label('Escola', original: original), 'Escola');
  });

  test('R19.9 categoria de sistema renomeada depois também não sai', () {
    expect(
      shareableDescription(
        clean: 'Saúde',
        original: null,
        type: TransactionType.purchase,
        categoryNames: const ['Farmácia'],
      ),
      'Compra',
    );
  });

  test('R19.9 o nome da categoria no lugar da descrição não sai', () {
    expect(label('Saúde'), 'Compra');
    expect(label('SAUDE', original: 'DROGARIA'), 'Compra');
  });

  test('R19.9 o Pix com o texto do banco não leva o nome do terceiro', () {
    for (final original in [nubankPix, bbPix]) {
      for (final type in [
        TransactionType.transferOut,
        TransactionType.purchase,
      ]) {
        expect(
          label(automatic(original), original: original, type: type),
          'Pix ou transferência',
        );
      }
    }
    expect(
      label(
        'Pix - Enviado - Fulano de Tal',
        original: bbPix,
        type: TransactionType.purchase,
      ),
      'Pix ou transferência',
    );
    expect(
      label(
        'Fulano de Tal',
        original: 'FULANO DE TAL',
        type: TransactionType.transferOut,
      ),
      'Pix ou transferência',
    );
  });

  test('R19.9 a descrição que a pessoa escreveu num Pix sai', () {
    expect(
      label(
        'Aluguel da praia',
        original: nubankPix,
        type: TransactionType.transferOut,
      ),
      'Aluguel da praia',
    );
  });

  test('R19.9 documento, agência ou conta nunca sai', () {
    for (final clean in [
      'Loja •••.123.456-••',
      'Loja 123.456.789-00',
      'Loja 12.345.678/0001-90',
      'Loja 12345678901',
      'Loja Agência: 1 Conta: 2-2',
      'Loja ***.123.456-**',
    ]) {
      expect(label(clean), 'Compra', reason: clean);
    }
  });
}
