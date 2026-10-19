/// Leitor CSV mínimo (RFC 4180): aspas, aspas escapadas (`""`) e separador
/// dentro de aspas. Devolve cada registro com o número da linha onde começa.
List<CsvRecord> readCsv(String text, {String? delimiter}) {
  final lines = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final sep = delimiter ?? _guessDelimiter(lines);
  final records = <CsvRecord>[];
  var fields = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var line = 1;
  var recordLine = 1;

  void endRecord() {
    fields.add(field.toString());
    field.clear();
    final isBlank = fields.length == 1 && fields.single.trim().isEmpty;
    if (!isBlank) records.add(CsvRecord(recordLine, fields));
    fields = <String>[];
  }

  for (var i = 0; i < lines.length; i++) {
    final char = lines[i];
    if (inQuotes) {
      if (char == '"') {
        if (i + 1 < lines.length && lines[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        if (char == '\n') line++;
        field.write(char);
      }
    } else if (char == '"') {
      inQuotes = true;
    } else if (char == sep) {
      fields.add(field.toString());
      field.clear();
    } else if (char == '\n') {
      endRecord();
      line++;
      recordLine = line;
    } else {
      field.write(char);
    }
  }
  if (field.isNotEmpty || fields.isNotEmpty) endRecord();
  return records;
}

class CsvRecord {
  const CsvRecord(this.lineNumber, this.fields);

  final int lineNumber;
  final List<String> fields;

  String get raw => fields.join(',');
}

String _guessDelimiter(String text) {
  final firstLine = text.split('\n').first;
  return ';'.allMatches(firstLine).length > ','.allMatches(firstLine).length
      ? ';'
      : ',';
}
