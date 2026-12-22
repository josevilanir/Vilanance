import 'dart:async';
import 'dart:convert';

import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/import_batches/data/statement_file_source.dart';

/// O seletor de arquivos e o share sheet do Android, no teste.
class FakeStatementFileSource implements StatementFileSource {
  /// O que o próximo "Escolher arquivo" devolve (nulo = voltou sem escolher).
  StatementFile? nextPick;

  /// O arquivo que "abriu o app" pelo share sheet.
  StatementFile? initialShare;

  Object? pickError;
  Object? takeError;

  final _shared = StreamController<StatementFile>.broadcast();

  void share(StatementFile file) => _shared.add(file);

  void shareError(Object error) => _shared.addError(error);

  @override
  Future<StatementFile?> pick() async {
    if (pickError case final error?) throw error;
    return nextPick;
  }

  @override
  Future<StatementFile?> takeShared() async {
    if (takeError case final error?) throw error;
    final file = initialShare;
    initialShare = null;
    return file;
  }

  @override
  Stream<StatementFile> get shared => _shared.stream;
}

/// Fatura do Nubank em CSV (sintética): valor positivo é compra.
StatementFile cardCsv(List<String> lines, {String name = 'fatura.csv'}) =>
    StatementFile(
      name,
      utf8.encode('date,title,amount\n${lines.join('\n')}\n'),
    );

/// Extrato de conta corrente em OFX (sintético), com um lançamento.
StatementFile ofxFile({required String bankId, required String accountId}) =>
    StatementFile(
      'extrato.ofx',
      utf8.encode(
        'OFXHEADER:100\nDATA:OFXSGML\nVERSION:102\n\n'
        '<OFX><BANKMSGSRSV1><STMTTRNRS><STMTRS>\n'
        '<BANKACCTFROM>\n<BANKID>$bankId\n<ACCTID>$accountId\n'
        '<ACCTTYPE>CHECKING\n</BANKACCTFROM>\n'
        '<BANKTRANLIST>\n<STMTTRN>\n<TRNTYPE>DEBIT\n<DTPOSTED>20261006\n'
        '<TRNAMT>-32.50\n<FITID>$accountId-1\n<NAME>Padaria Real\n</STMTTRN>\n'
        '</BANKTRANLIST>\n</STMTRS></STMTTRNRS></BANKMSGSRSV1></OFX>\n',
      ),
    );
