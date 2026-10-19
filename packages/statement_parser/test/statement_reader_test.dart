import 'dart:convert';
import 'dart:io';

import 'package:finance_core/finance_core.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:test/test.dart';

List<int> fixture(String name) => File('test/fixtures/$name').readAsBytesSync();

ParsedLine lineWith(ParsedStatement s, String descriptionStart) =>
    s.lines.firstWhere((l) => l.description.startsWith(descriptionStart));

void main() {
  group('Fatura Nubank CSV', () {
    final s = parseStatement(fixture('nubank_fatura_2026-10.csv'));

    test('R4.2 detecta formato, banco e tipo de conta pelo conteúdo', () {
      expect(s.format, StatementFormat.nubankCardCsv);
      expect(s.institution, Institution.nubank);
      expect(s.accountKind, AccountKind.creditCard);
    });

    test('R4.5 conta lidos e ignorados, com motivo', () {
      expect(s.readCount, 9);
      expect(s.ignoredCount, 2);
      expect(
        s.ignored.map((i) => i.reason),
        containsAll(['data inválida', 'valor inválido']),
      );
      expect(s.ignored.first.lineNumber, 11);
    });

    test('inverte o sinal: cobrança vira saída', () {
      expect(lineWith(s, 'Cinemark').amountCents, -3750);
      expect(lineWith(s, 'Cinemark').type, TransactionType.purchase);
      expect(lineWith(s, 'Cinemark').date, DateTime.utc(2026, 10, 4));
    });

    test('classifica pagamento, estorno e IOF (§5.2)', () {
      expect(
        lineWith(s, 'Pagamento recebido').type,
        TransactionType.billPayment,
      );
      expect(lineWith(s, 'Pagamento recebido').amountCents, 150000);
      expect(lineWith(s, 'Estorno de "Netflix"').type, TransactionType.refund);
      expect(lineWith(s, 'Estorno').amountCents, 5590);
      expect(lineWith(s, 'IOF de "Spotify"').type, TransactionType.iof);
    });

    test('lê campo entre aspas com vírgula', () {
      expect(lineWith(s, 'Restaurante').description, 'Restaurante Sabor, Arte');
    });

    test('R8.1 extrai a parcela', () {
      expect(lineWith(s, 'Magazineluiza').installment, Installment(1, 10));
    });

    test('período do lote vai da primeira à última data lida', () {
      expect(s.periodStart, DateTime.utc(2026, 9, 26));
      expect(s.periodEnd, DateTime.utc(2026, 10, 20));
    });
  });

  group('Extrato Nubank CSV', () {
    final s = parseStatement(fixture('nubank_conta_2026-10.csv'));

    test('R4.2 detecta conta corrente Nubank', () {
      expect(s.format, StatementFormat.nubankAccountCsv);
      expect(s.institution, Institution.nubank);
      expect(s.accountKind, AccountKind.checking);
    });

    test('mantém o sinal do extrato e o identificador', () {
      final barber = lineWith(s, 'Compra no débito');
      expect(barber.amountCents, -4500);
      expect(barber.type, TransactionType.purchase);
      expect(barber.externalId, '6a1f-0003');
    });

    test('classifica Pix, pagamento de fatura e rendimento (§5.2)', () {
      expect(
        lineWith(s, 'Transferência recebida').type,
        TransactionType.transferIn,
      );
      expect(
        lineWith(s, 'Transferência enviada').type,
        TransactionType.transferOut,
      );
      expect(
        lineWith(s, 'Pagamento de fatura').type,
        TransactionType.billPayment,
      );
      expect(lineWith(s, 'Rendimento').type, TransactionType.income);
    });

    test('R4.5 rejeita 31/02 em vez de virar março', () {
      expect(s.readCount, 5);
      expect(s.ignored.single.reason, 'data inválida');
    });
  });

  group('OFX do BB (SGML, Latin-1, CRLF)', () {
    final s = parseStatement(fixture('bb_corrente_2026-10.ofx'));

    test('R4.2 detecta BB conta corrente', () {
      expect(s.format, StatementFormat.ofx);
      expect(s.institution, Institution.bancoDoBrasil);
      expect(s.accountKind, AccountKind.checking);
      expect(s.accountIdHint, '98765-4');
    });

    test('usa o período declarado (DTSTART/DTEND)', () {
      expect(s.periodStart, DateTime.utc(2026, 10, 1));
      expect(s.periodEnd, DateTime.utc(2026, 10, 18));
    });

    test('R4.5 ignora saldo e data quebrada, com motivo', () {
      expect(s.readCount, 5);
      expect(s.ignored.map((i) => i.reason), [
        'linha de saldo',
        'data inválida',
      ]);
    });

    test('decodifica Latin-1 e junta NAME + MEMO', () {
      expect(lineWith(s, 'Tarifa').description, 'Tarifa Pacote de Serviços');
      expect(lineWith(s, 'Tarifa').type, TransactionType.fee);
      expect(
        lineWith(s, 'Compra com Cartão').description,
        'Compra com Cartão - 06/10 12:31 PADARIA REAL',
      );
    });

    test('aceita vírgula decimal e classifica (§5.2)', () {
      expect(lineWith(s, 'Compra com Cartão').amountCents, -3250);
      expect(lineWith(s, 'Proventos').type, TransactionType.income);
      expect(lineWith(s, 'Pagto cartão').type, TransactionType.billPayment);
      expect(lineWith(s, 'Pix - Enviado').type, TransactionType.transferOut);
    });

    test('lê o saldo declarado', () {
      expect(s.ledgerBalanceCents, 285760);
    });
  });

  group('OFX de cartão Nubank (XML v2)', () {
    final s = parseStatement(fixture('nubank_cartao_2026-10.ofx'));

    test('R4.2 detecta cartão Nubank', () {
      expect(s.institution, Institution.nubank);
      expect(s.accountKind, AccountKind.creditCard);
      expect(s.readCount, 4);
    });

    test('OFX de cartão já vem com cobrança negativa', () {
      expect(lineWith(s, 'Cinemark').amountCents, -3750);
      expect(
        lineWith(s, 'Pagamento recebido').type,
        TransactionType.billPayment,
      );
      expect(lineWith(s, 'Estorno').type, TransactionType.refund);
      expect(lineWith(s, 'Magazineluiza').installment, Installment(1, 10));
      expect(lineWith(s, 'Cinemark').externalId, 'a1');
    });

    test('período declarado ignora a hora e o fuso', () {
      expect(s.periodStart, DateTime.utc(2026, 9, 26));
      expect(s.periodEnd, DateTime.utc(2026, 10, 25));
    });
  });

  group('R5.1 hash do arquivo', () {
    test('mesmo conteúdo, mesmo hash; conteúdo diferente, hash diferente', () {
      final a = parseStatement(fixture('nubank_fatura_2026-10.csv'));
      final b = parseStatement(fixture('nubank_fatura_2026-10.csv'));
      final c = parseStatement(fixture('nubank_conta_2026-10.csv'));
      expect(a.fileHash, b.fileHash);
      expect(a.fileHash, isNot(c.fileHash));
      expect(a.fileHash, hasLength(64));
    });
  });

  group('formatos não suportados', () {
    test('CSV com outro cabeçalho', () {
      expect(
        () => parseStatement(utf8.encode('a,b,c\n1,2,3\n')),
        throwsA(isA<UnsupportedStatementException>()),
      );
    });

    test('arquivo vazio', () {
      expect(
        () => parseStatement(const []),
        throwsA(isA<UnsupportedStatementException>()),
      );
    });

    test('BOM no início não atrapalha a detecção', () {
      final bytes = [
        ...utf8.encode('﻿'),
        ...utf8.encode('date,title,amount\n2026-10-01,Loja,1.00\n'),
      ];
      expect(parseStatement(bytes).format, StatementFormat.nubankCardCsv);
    });
  });

  group('parseDecimalCents', () {
    test('converte sem passar por double', () {
      expect(parseDecimalCents('-45.90'), -4590);
      expect(parseDecimalCents('45,9'), 4590);
      expect(parseDecimalCents('+1500'), 150000);
      expect(parseDecimalCents('0.07'), 7);
      expect(parseDecimalCents('1234567.89'), 123456789);
    });

    test('rejeita texto inválido', () {
      expect(parseDecimalCents('abc'), isNull);
      expect(parseDecimalCents('1.234,56'), isNull);
      expect(parseDecimalCents(''), isNull);
    });
  });
}
