import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

String categoryIdOf(SystemCategory c) => 'sys-${c.name}';

final systemRules = toMerchantRules(systemMerchantRules, categoryIdOf);

MerchantRule exactRule(String pattern, {String? name, String? category}) =>
    MerchantRule(
      id: 'u-$pattern',
      pattern: pattern,
      matchType: RuleMatchType.exact,
      origin: RuleOrigin.user,
      createdAt: DateTime.utc(2026, 9),
      cleanName: name,
      categoryId: category,
    );

void main() {
  group('R6.4 compra com cartão', () {
    test(
      'duas compras na mesma loja em dias diferentes têm o mesmo núcleo',
      () {
        const first = 'Compra com Cartão - 02/12 16:53 LOJA DO ZE';
        const second = 'Compra com Cartão - 09/12 08:10 LOJA DO ZE';

        expect(merchantCore(first), 'LOJA DO ZE');
        expect(merchantCore(second), merchantCore(first));
      },
    );

    test('a mesma regra casa nas duas compras', () {
      final rule = exactRule('LOJA DO ZE', name: 'Zé', category: 'c-mercado');

      for (final text in [
        'Compra com Cartão - 02/12 16:53 LOJA DO ZE',
        'Compra com Cartão - 09/12 08:10 LOJA DO ZE',
      ]) {
        final r = resolveMerchant(text, [rule]);
        expect(r.cleanName, 'Zé', reason: text);
        expect(r.categoryId, 'c-mercado', reason: text);
      }
    });

    test('o nome limpo perde tipo, data e hora', () {
      expect(
        resolveMerchant('Compra com Cartão - 05/12 19:40 LOJA', []).cleanName,
        'Loja',
      );
    });

    test('o prefixo de adquirente depois da data também sai', () {
      expect(
        merchantCore('Compra com Cartão - 20/12 20:34 MP*LOJADAANA'),
        'LOJADAANA',
      );
    });

    test('cidade e UF do fim continuam saindo', () {
      expect(
        merchantCore(
          'Compra com Cartão - 05/12 19:40 PADARIA REAL SAO PAULO SP',
        ),
        'PADARIA REAL',
      );
    });

    test('regra de sistema casa pelo estabelecimento', () {
      final r = resolveMerchant(
        'Compra com Cartão - 05/12 19:40 CINEMARK PIRACICABA',
        systemRules,
      );
      expect(r.cleanName, 'Cinemark');
      expect(r.categoryId, 'sys-leisure');
    });
  });

  group('R6.4 Pix', () {
    test('Pix enviado vira só o favorecido, sem perder o final do nome', () {
      const text = 'Pix - Enviado - 02/12 09:38 MARIA SILVA BEZERRA MA';

      expect(merchantCore(text), 'MARIA SILVA BEZERRA MA');
      expect(resolveMerchant(text, []).cleanName, 'Maria Silva Bezerra Ma');
    });

    test('Pix recebido vira "Pix de Fulano" e o CPF sai do nome', () {
      const text = 'Pix - Recebido - 07/12 18:05 12345678909 JOAO V S';

      expect(merchantCore(text), 'PIX DE JOAO V S');
      expect(resolveMerchant(text, []).cleanName, 'Pix de Joao V S');
    });

    test('CPF com zeros à esquerda (14 dígitos) também sai', () {
      expect(
        merchantCore('Pix - Recebido - 12/12 10:21 00012345678909 JOAO'),
        'PIX DE JOAO',
      );
    });

    test('Pix recebimento devolvido vira "Pix devolvido a Fulano"', () {
      const text = 'Pix-Recebimento devolvido - 11/12 18:42 JOAO DE SOUZA';

      expect(merchantCore(text), 'PIX DEVOLVIDO A JOAO DE SOUZA');
      expect(
        resolveMerchant(text, []).cleanName,
        'Pix Devolvido a Joao de Souza',
      );
    });

    test('enviado e recebido da mesma pessoa têm núcleos diferentes', () {
      final sent = merchantCore('Pix - Enviado - 02/12 09:38 ANA PAULA LIMA');
      final received = merchantCore(
        'Pix - Recebido - 03/12 10:00 12345678909 ANA PAULA LIMA',
      );

      expect(sent, isNot(received));
    });

    test('a regra do enviado não dá categoria ao recebido (R7.6)', () {
      final rule = exactRule('ANA PAULA LIMA', category: 'c-gasto');

      expect(
        resolveMerchant('Pix - Enviado - 02/12 09:38 ANA PAULA LIMA', [
          rule,
        ]).categoryId,
        'c-gasto',
      );
      expect(
        resolveMerchant(
          'Pix - Recebido - 03/12 10:00 12345678909 ANA PAULA LIMA',
          [rule],
        ).categoryId,
        isNull,
      );
    });

    test('nome de pessoa que termina como UF não perde o final', () {
      expect(
        merchantCore('Pix - Enviado - 02/12 09:38 CARLOS ALBERTO DE SP'),
        'CARLOS ALBERTO DE SP',
      );
      expect(
        merchantCore('Pix - Recebido - 02/12 09:38 12345678909 PEDRO RJ'),
        'PIX DE PEDRO RJ',
      );
    });

    test('Pix enviado ao iFood continua na regra de sistema', () {
      final r = resolveMerchant(
        'Pix - Enviado - 02/12 09:38 IFOOD.COM AGENCIA DE REST',
        systemRules,
      );
      expect(r.cleanName, 'iFood');
      expect(r.categoryId, 'sys-restaurants');
    });
  });

  group('R6.4 proventos', () {
    test('Proventos TED vira Proventos, sem banco, agência nem CPF', () {
      const text = 'Proventos TED - 104 1234    12345678909 FULANO';

      expect(merchantCore(text), 'PROVENTOS');
      expect(resolveMerchant(text, []).cleanName, 'Proventos');
    });
  });

  group('R6.4 só o formato exato do BB', () {
    test('texto de outro banco não muda', () {
      expect(merchantCore('NU PAGAMENTOS - IP'), 'NU PAGAMENTOS - IP');
      expect(merchantCore('Pagto cartão crédito'), 'PAGTO CARTAO CREDITO');
      expect(
        merchantCore('Transferência Pix recebida'),
        'TRANSFERENCIA PIX RECEBIDA',
      );
      expect(merchantCore('PADARIA REAL SAO PAULO SP'), 'PADARIA REAL');
    });

    test('sem data e hora o descritor não é reconhecido', () {
      expect(
        merchantCore('Compra com Cartão - LOJA DO ZE'),
        'COMPRA COM CARTAO - LOJA DO ZE',
      );
      expect(
        merchantCore('Pix - Enviado - MARIA SILVA'),
        'PIX - ENVIADO - MARIA SILVA',
      );
      expect(
        merchantCore('Pix - Recebido - 07/12 JOAO'),
        'PIX - RECEBIDO - 07/12 JOAO',
      );
    });

    test('Proventos sem a agência e o CPF não é reconhecido', () {
      expect(merchantCore('Proventos TED - FULANO'), 'PROVENTOS TED - FULANO');
    });
  });

  group('R6.4 regras de sistema novas', () {
    test('cada loja cai na categoria certa', () {
      final expected = {
        'Cinépolis Shopping': ('Cinépolis', 'sys-leisure'),
        'Lojas Americanas 123': ('Americanas', 'sys-shopping'),
        'Centauro Loja 45': ('Centauro', 'sys-shopping'),
        'Livraria Leitura': ('Livraria Leitura', 'sys-shopping'),
      };

      expected.forEach((text, want) {
        final r = resolveMerchant(text, systemRules);
        expect(r.cleanName, want.$1, reason: text);
        expect(r.categoryId, want.$2, reason: text);
      });
    });
  });
}
