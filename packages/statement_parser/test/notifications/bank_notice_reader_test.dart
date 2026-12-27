import 'package:statement_parser/statement_parser.dart';
import 'package:test/test.dart';

const nubank = 'com.nu.production';
const bb = 'br.com.bb.android';

BankNotice read(
  String text, {
  String package = nubank,
  String title = 'Compra aprovada',
}) => readBankNotice(package: package, title: title, text: text);

Matcher understood(
  int amountCents,
  String merchant,
  BankNoticeKind kind, [
  int installments = 1,
]) => isA<UnderstoodNotice>()
    .having((n) => n.amountCents, 'amountCents', amountCents)
    .having((n) => n.merchant, 'merchant', merchant)
    .having((n) => n.kind, 'kind', kind)
    .having((n) => n.installments, 'installments', installments);

final ignored = isA<IgnoredNotice>();
final unread = isA<UnreadNotice>();

void main() {
  group('R14.1 compras do Nubank', () {
    test('R14.1 lê compra no crédito', () {
      expect(
        read(
          'Compra de R\$ 52,90 APROVADA em PADARIA PAO QUENTE '
          'para o cartão com final 1234.',
        ),
        understood(5290, 'PADARIA PAO QUENTE', BankNoticeKind.creditPurchase),
      );
    });

    test('R14.1 lê compra no débito', () {
      expect(
        read('Compra no débito de R\$ 23,50 APROVADA em MERCADO BOM PRECO.'),
        understood(2350, 'MERCADO BOM PRECO', BankNoticeKind.debitPurchase),
      );
    });

    test('R14.1 lê parcelada com milhar e devolve o total', () {
      expect(
        read(
          'Compra de R\$ 1.200,00 em 3x APROVADA em MAGAZINE LOJA '
          'para o cartão com final 1234.',
        ),
        understood(120000, 'MAGAZINE LOJA', BankNoticeKind.creditPurchase, 3),
      );
    });

    test('R14.1 lê parcelas depois do estabelecimento', () {
      expect(
        read(
          'Compra de R\$ 1.299,00 aprovada em MAGAZINE LUIZA em 10x '
          'no cartão final 1234.',
        ),
        understood(129900, 'MAGAZINE LUIZA', BankNoticeKind.creditPurchase, 10),
      );
    });

    test('R14.1 mantém o descritor com asterisco', () {
      expect(
        read('Compra de R\$ 89,90 APROVADA em IFOOD *RESTAURANTE.'),
        understood(8990, 'IFOOD *RESTAURANTE', BankNoticeKind.creditPurchase),
      );
    });

    test('R14.1 mantém ponto dentro do nome da loja', () {
      expect(
        read('Compra de R\$ 10,00 APROVADA em AMAZON.COM.BR.'),
        understood(1000, 'AMAZON.COM.BR', BankNoticeKind.creditPurchase),
      );
    });
  });

  group('R14.1 compras do Banco do Brasil', () {
    test('R14.1 lê compra no Ourocard sem tipo', () {
      expect(
        read(
          'Compra no Ourocard final 9876 aprovada: R\$ 120,00 em '
          'SUPERMERCADO ABC.',
          package: bb,
        ),
        understood(12000, 'SUPERMERCADO ABC', BankNoticeKind.purchase),
      );
    });

    test('R14.1 lê o estabelecimento depois do horário', () {
      expect(
        read(
          'Compra aprovada no seu cartão final 4321 de R\$ 87,45 em 14/12 '
          'às 10:30, POSTO SHELL.',
          package: bb,
        ),
        understood(8745, 'POSTO SHELL', BankNoticeKind.purchase),
      );
    });

    test('R14.1 respeita o tipo quando o BB o diz', () {
      expect(
        read('Compra no crédito aprovada: R\$ 9,00 em CAFE.', package: bb),
        understood(900, 'CAFE', BankNoticeKind.creditPurchase),
      );
    });
  });

  group('R14.3 Pix e transferência enviados', () {
    for (final package in [nubank, bb]) {
      test('R14.3 lê Pix enviado ($package)', () {
        expect(
          read(
            'Pix enviado de R\$ 60,00 para CARLOS.',
            package: package,
            title: 'Pix enviado',
          ),
          understood(6000, 'CARLOS', BankNoticeKind.transferSent),
        );
      });

      test('R14.3 lê transferência enviada ($package)', () {
        expect(
          read(
            'Você enviou uma transferência de R\$ 150,00 para Maria Souza.',
            package: package,
            title: 'Transferência enviada',
          ),
          understood(15000, 'Maria Souza', BankNoticeKind.transferSent),
        );
      });
    }
  });

  group('R14.1 parcelas devolvem o total', () {
    for (final amount in [
      'R\$ 300,00 em 3x',
      '3x de R\$ 100,00',
      'R\$ 300,00 em 3x de R\$ 100,00',
      'R\$ 300,00 em 3 vezes',
      '3 parcelas de R\$ 100,00',
    ]) {
      test('R14.1 "$amount" são 30000', () {
        expect(
          read('Compra de $amount APROVADA em LOJA.'),
          understood(30000, 'LOJA', BankNoticeKind.creditPurchase, 3),
        );
      });
    }

    test('R14.9 parcelada sem número de parcelas não é entendida', () {
      expect(read('Compra parcelada de R\$ 300,00 APROVADA em LOJA.'), unread);
    });

    test('R14.9 zero parcelas não é entendido', () {
      expect(read('Compra de R\$ 300,00 em 0x APROVADA em LOJA.'), unread);
    });

    test('R14.1 número com x no nome da loja não é parcela', () {
      expect(
        read('Compra de R\$ 30,00 APROVADA em BAR 4X4.'),
        understood(3000, 'BAR 4X4', BankNoticeKind.creditPurchase),
      );
    });
  });

  group('R14.1 saldo e limite não trocam o valor', () {
    for (final tail in [
      'Limite disponível: R\$ 1.000,00',
      'Limite disponível de R\$ 1.000,00.',
      'Saldo: R\$ 2.345,67',
      'Seu saldo é de R\$ 2.345,67.',
      'Novo limite R\$ 800,00',
    ]) {
      test('R14.1 ignora "$tail"', () {
        expect(
          read('Compra de R\$ 52,90 APROVADA em PADARIA. $tail'),
          understood(5290, 'PADARIA', BankNoticeKind.creditPurchase),
        );
        expect(
          read('Compra de R\$ 52,90 APROVADA em PADARIA\n$tail'),
          understood(5290, 'PADARIA', BankNoticeKind.creditPurchase),
        );
      });
    }

    for (final merchant in [
      'LOJA LIMITE',
      'SALDO FINAL MODAS',
      'CAFE CANCELADO',
      'SEU JOAO LANCHES',
      'EMPORIO DA FATURA',
      'BAR DO CREDITO E DEBITO',
    ]) {
      test('R14.1 não perde a loja "$merchant"', () {
        expect(
          read('Compra de R\$ 12,00 APROVADA em $merchant.'),
          understood(1200, merchant, BankNoticeKind.creditPurchase),
        );
      });
    }

    test('R14.9 dois valores sem explicação não são entendidos', () {
      expect(
        read('Compra de R\$ 10,00 APROVADA em LOJA. Taxa de R\$ 2,00.'),
        unread,
      );
    });
  });

  group('R14.1 ignorados', () {
    const texts = [
      'Compra de R\$ 10,00 recusada em LOJA.',
      'Compra de R\$ 10,00 em LOJA recusada.',
      'Compra de R\$ 10,00 negada em LOJA.',
      'Compra de R\$ 10,00 não aprovada em LOJA.',
      'Compra de R\$ 10,00 em LOJA não foi aprovada.',
      'Compra de R\$ 10,00 não autorizada em LOJA.',
      'Compra de R\$ 10,00 NAO APROVADA em LOJA.',
      'Compra de R\$ 10,00 na\u0303o aprovada em LOJA.',
      'Estorno de R\$ 10,00 de LOJA aprovado.',
      'Compra de R\$ 10,00 em LOJA foi estornada.',
      'Compra de R\$ 10,00 em LOJA cancelada.',
      'Você recebeu um Pix de R\$ 60,00 de CARLOS.',
      'Pix recebido de R\$ 60,00 de CARLOS.',
      'Transferência recebida de R\$ 150,00.',
      'Você recebeu uma transferência enviada por Maria de R\$ 5,00.',
      'Pix de R\$ 60,00 para CARLOS não foi enviado.',
      'Sua fatura de R\$ 500,00 fechou.',
      'Pagamento da fatura de R\$ 500,00 realizado.',
      'Seu limite aumentou para R\$ 3.000,00.',
      'Você tem um empréstimo pré-aprovado de R\$ 5.000,00.',
      'Aproveite: ganhe R\$ 20,00 indicando amigos.',
      'Parcele sua próxima compra acima de R\$ 100,00.',
      'Sua compra de R\$ 900,00 está pré-aprovada em LOJA.',
      'Seu código chegou.',
      'Compra aprovada em LOJA.',
      '',
    ];
    for (final text in texts) {
      test('R14.1 ignora "$text"', () {
        expect(read(text, title: 'Aviso'), ignored);
        expect(read(text, title: 'Aviso', package: bb), ignored);
      });
    }

    test('R14.1 ignora pacote fora da lista', () {
      expect(
        read(
          'Compra de R\$ 52,90 APROVADA em PADARIA.',
          package: 'com.outro.banco',
        ),
        ignored,
      );
    });
  });

  group('R14.9 não entendidos', () {
    const texts = [
      'Compra de R\$ 52,90 APROVADA.',
      'Compra de R\$ 52,90 APROVADA no seu cartão final 1234.',
      'Compra de R\$ 52,90 APROVADA em seu cartão final 1234.',
      'Compra de R\$ 52.90 APROVADA em LOJA.',
      'Compra de R\$ 5,9 APROVADA em LOJA.',
      'Compra de R\$ 0,00 APROVADA em LOJA.',
      'Compra de R\$ 99999999999999999999,00 APROVADA em LOJA.',
      'Compra de R\$ 10,00 em LOJA.',
      'Pix agendado: R\$ 60,00 serão enviados para CARLOS.',
      'Pix enviado de R\$ 60,00.',
      'Pix agendado realizado: R\$ 60,00 para CARLOS.',
      'Débito de R\$ 30,00 na sua conta.',
      'Carlos enviou um Pix de R\$ 60,00 para você.',
    ];
    for (final text in texts) {
      test('R14.9 não chuta "$text"', () {
        expect(read(text, title: 'Aviso'), unread);
      });
    }
  });

  test('R14.9 texto longo demais não é entendido', () {
    expect(read('Compra de R\$ 1,00 APROVADA em LOJA. ${'a ' * 1000}'), unread);
  });

  group('R14.1 tolera variações do texto', () {
    test('R14.1 NBSP, quebras de linha e R\$ colado', () {
      expect(
        read(
          'COMPRA DE R\$\u00a052,90\nAPROVADA EM\n\nPADARIA\u00a0PÃO '
          'QUENTE\npara o cartao com final 1234',
        ),
        understood(5290, 'PADARIA PÃO QUENTE', BankNoticeKind.creditPurchase),
      );
      expect(
        read('compra de R\$52,90 aprovada em Açaí.'),
        understood(5290, 'Açaí', BankNoticeKind.creditPurchase),
      );
    });

    test('R14.1 valor repetido no título conta uma vez', () {
      expect(
        read(
          'Compra de R\$ 52,90 APROVADA em PADARIA.',
          title: 'Compra de R\$ 52,90 aprovada',
        ),
        understood(5290, 'PADARIA', BankNoticeKind.creditPurchase),
      );
    });

    test('R14.9 nenhuma entrada lança exceção', () {
      final strange = [
        'R\$',
        'R\$ ,',
        'R\$ 1.2.3.4',
        '\u0000\ud800 R\$ 1,00 \udfff',
        '((([[[*+?^\$ R\$ 1,00',
        'İİİ compra aprovada R\$ 1,00 em İ',
        'compra aprovada em ' * 5000,
        'R\$ ${'1' * 20000}',
        'compra aprovada R\$ 1,00 em ${'a ' * 20000}',
        'limite ' * 5000,
        ' ' * 100000,
      ];
      final watch = Stopwatch()..start();
      for (final text in strange) {
        for (final package in [nubank, bb, '']) {
          expect(
            () => readBankNotice(package: package, title: text, text: text),
            returnsNormally,
          );
        }
      }
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    });
  });
}
