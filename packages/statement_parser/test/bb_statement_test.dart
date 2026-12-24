import 'dart:convert';
import 'dart:io';

import 'package:finance_core/finance_core.dart';
import 'package:statement_parser/src/ofx/bb_memo_date.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:test/test.dart';

List<int> fixture(String name) => File('test/fixtures/$name').readAsBytesSync();

ParsedLine lineWith(ParsedStatement s, String memoStart) =>
    s.lines.firstWhere((l) => l.description.contains(memoStart));

ParsedLine singleLine({
  required String posted,
  String? memo,
  String name = 'Compra com Cartão',
  String amount = '-10.00',
  String org = 'Banco do Brasil',
  String bankId = '1',
  bool card = false,
}) {
  final tag = card ? 'CREDITCARDMSGSRSV1' : 'BANKMSGSRSV1';
  final stmt = card ? 'CCSTMTRS' : 'STMTRS';
  final nameTag = name.isEmpty ? '' : '<NAME>$name</NAME>';
  final memoTag = memo == null ? '' : '<MEMO>$memo</MEMO>';
  final text =
      '''
OFXHEADER:100
DATA:OFXSGML

<OFX>
<SIGNONMSGSRSV1><SONRS><FI><ORG>$org</ORG><FID>$bankId</FID></FI></SONRS></SIGNONMSGSRSV1>
<$tag><STMTTRNRS><$stmt>
<BANKACCTFROM><BANKID>$bankId</BANKID><ACCTID>1</ACCTID></BANKACCTFROM>
<BANKTRANLIST>
<STMTTRN>
<DTPOSTED>${posted}000000[-3:BRT]</DTPOSTED>
<TRNAMT>$amount</TRNAMT>
<FITID>1</FITID>
$nameTag
$memoTag
</STMTTRN>
</BANKTRANLIST>
</$stmt></STMTTRNRS></$tag>
</OFX>
''';
  return parseStatement(utf8.encode(text)).lines.single;
}

void main() {
  group('OFX do BB, extrato de dezembro (folhas com fechamento)', () {
    final s = parseStatement(fixture('bb_corrente_2026-12.ofx'));

    test('R4.11 o extrato de dezembro é BB conta corrente, com saldo', () {
      expect(s.institution, Institution.bancoDoBrasil);
      expect(s.accountKind, AccountKind.checking);
      expect(s.accountIdHint, '98765-4');
      expect(s.ledgerBalanceCents, 180135);
    });

    test('R4.11 lê oito lançamentos e ignora só o saldo anterior', () {
      expect(s.readCount, 8);
      expect(s.ignored.map((i) => i.reason), ['linha de saldo']);
    });

    test('R4.11 compra de sábado lançada na segunda vale a data da compra', () {
      final line = lineWith(s, 'MERCADO BOA VISTA');
      expect(line.date, DateTime.utc(2026, 12, 5));
      expect(line.amountCents, -8735);
      expect(
        line.description,
        'Compra com Cartão - 05/12 19:40 MERCADO BOA VISTA',
      );
    });

    test('R4.11 data do MEMO igual à do lançamento não muda nada', () {
      expect(lineWith(s, 'MARIA SOUZA').date, DateTime.utc(2026, 12, 2));
      expect(lineWith(s, 'JOAO PEREIRA').date, DateTime.utc(2026, 12, 7));
      expect(lineWith(s, 'CARLOS ALMEIDA').date, DateTime.utc(2026, 12, 11));
    });

    test('R4.11 MEMO sem DD/MM no início usa a data do lançamento', () {
      final proventos = lineWith(s, 'ANA COSTA');
      expect(proventos.date, DateTime.utc(2026, 12, 10));
      expect(
        proventos.description,
        'Proventos TED - 104 1234    12345678909 ANA COSTA',
      );
      expect(lineWith(s, 'Pagto cartão').date, DateTime.utc(2026, 12, 18));
    });

    test('R4.11 loja com TED ou PIX no nome continua compra', () {
      expect(lineWith(s, 'UNITED').type, TransactionType.purchase);
      expect(lineWith(s, 'PIXEL').type, TransactionType.purchase);
      expect(lineWith(s, 'MERCADO').type, TransactionType.purchase);
    });

    test('R4.11 Proventos TED com valor positivo é receita', () {
      expect(lineWith(s, 'ANA COSTA').type, TransactionType.income);
      expect(lineWith(s, 'ANA COSTA').amountCents, 320000);
    });

    test('R4.11 o tipo sai do NAME nas demais linhas do BB', () {
      expect(lineWith(s, 'MARIA SOUZA').type, TransactionType.transferOut);
      expect(lineWith(s, 'JOAO PEREIRA').type, TransactionType.transferIn);
      expect(lineWith(s, 'CARLOS ALMEIDA').type, TransactionType.transferOut);
      expect(lineWith(s, 'Pagto cartão').type, TransactionType.billPayment);
    });
  });

  group('R4.11 data do MEMO do BB', () {
    test('R4.11 virada de ano: 31/12 lançado em 02/01 é do ano anterior', () {
      final line = singleLine(posted: '20270102', memo: '31/12 21:00 LOJA');
      expect(line.date, DateTime.utc(2026, 12, 31));
    });

    test('R4.11 data do MEMO posterior ao lançamento vale DTPOSTED', () {
      final line = singleLine(posted: '20261216', memo: '20/12 10:00 LOJA');
      expect(line.date, DateTime.utc(2026, 12, 16));
    });

    test('R4.11 data do MEMO de outro mês, adiante, vale DTPOSTED', () {
      final line = singleLine(posted: '20261230', memo: '02/01 10:00 LOJA');
      expect(line.date, DateTime.utc(2026, 12, 30));
    });

    test('R4.11 7 dias antes ainda vale a data do MEMO', () {
      final line = singleLine(posted: '20261216', memo: '09/12 10:00 LOJA');
      expect(line.date, DateTime.utc(2026, 12, 9));
    });

    test('R4.11 8 dias antes é distante demais e vale DTPOSTED', () {
      final line = singleLine(posted: '20261216', memo: '08/12 10:00 LOJA');
      expect(line.date, DateTime.utc(2026, 12, 16));
    });

    test('R4.11 dia inexistente no MEMO vale DTPOSTED', () {
      final line = singleLine(posted: '20261202', memo: '31/11 10:00 LOJA');
      expect(line.date, DateTime.utc(2026, 12, 2));
    });

    test('R4.11 29/02 vale só em ano bissexto', () {
      final leap = singleLine(posted: '20280301', memo: '29/02 10:00 LOJA');
      expect(leap.date, DateTime.utc(2028, 2, 29));
      final common = singleLine(posted: '20270301', memo: '29/02 10:00 LOJA');
      expect(common.date, DateTime.utc(2027, 3, 1));
    });

    test('R4.11 MEMO com ano ou sem espaço depois do DD/MM não é data', () {
      final withYear = singleLine(posted: '20261207', memo: '05/12/2026 LOJA');
      expect(withYear.date, DateTime.utc(2026, 12, 7));
      final glued = singleLine(posted: '20261207', memo: '05/123 LOJA');
      expect(glued.date, DateTime.utc(2026, 12, 7));
    });

    test('R4.11 sem MEMO vale DTPOSTED', () {
      final line = singleLine(posted: '20261207');
      expect(line.date, DateTime.utc(2026, 12, 7));
    });

    test('R4.11 fora do BB a data do MEMO não é usada', () {
      final nubank = singleLine(
        posted: '20261207',
        memo: '05/12 19:40 LOJA',
        org: 'NU PAGAMENTOS S.A.',
        bankId: '260',
      );
      expect(nubank.date, DateTime.utc(2026, 12, 7));
    });

    test('R4.11 cartão do BB não usa a data do MEMO', () {
      final card = singleLine(
        posted: '20261207',
        memo: '05/12 19:40 LOJA',
        card: true,
      );
      expect(card.date, DateTime.utc(2026, 12, 7));
    });

    test('R4.11 sem NAME o tipo sai do MEMO', () {
      final line = singleLine(
        posted: '20261207',
        name: '',
        memo: 'Tarifa Pacote de Serviços',
      );
      expect(line.type, TransactionType.fee);
    });

    test('R4.11 NAME de compra manda no tipo mesmo com tarifa no MEMO', () {
      final line = singleLine(
        posted: '20261207',
        memo: '07/12 10:00 TARIFA BAR',
      );
      expect(line.type, TransactionType.purchase);
    });
  });

  group('bbPurchaseDate', () {
    test('R4.11 devolve DTPOSTED quando o MEMO é nulo', () {
      final posted = DateTime.utc(2026, 12, 7);
      expect(bbPurchaseDate(null, posted), posted);
    });

    test('R4.11 devolve a data do MEMO quando cai de 0 a 7 dias antes', () {
      final posted = DateTime.utc(2026, 12, 7);
      expect(bbPurchaseDate('07/12 08:00 X', posted), posted);
      expect(
        bbPurchaseDate('05/12 19:40 X', posted),
        DateTime.utc(2026, 12, 5),
      );
      expect(
        bbPurchaseDate('30/11 19:40 X', posted),
        DateTime.utc(2026, 11, 30),
      );
      expect(bbPurchaseDate('29/11 19:40 X', posted), posted);
    });
  });
}
