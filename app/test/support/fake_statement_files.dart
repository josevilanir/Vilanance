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

  final _shared = StreamController<StatementFile>.broadcast();

  void share(StatementFile file) => _shared.add(file);

  @override
  Future<StatementFile?> pick() async => nextPick;

  @override
  Future<StatementFile?> takeShared() async {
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
