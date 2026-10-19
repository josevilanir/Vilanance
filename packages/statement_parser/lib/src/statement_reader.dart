import 'package:crypto/crypto.dart';
import 'package:finance_core/finance_core.dart';

import 'csv/csv_reader.dart';
import 'nubank/nubank_account_csv.dart';
import 'nubank/nubank_card_csv.dart';
import 'ofx/ofx_parser.dart';
import 'parsed_statement.dart';
import 'text/amounts.dart';
import 'text/dates.dart';
import 'text/decoding.dart';

/// Lê um arquivo de fatura/extrato. Formato, banco e tipo de conta são
/// detectados pelo conteúdo, nunca pelo nome do arquivo (R4.2).
///
/// Lança [UnsupportedStatementException] se o conteúdo não for de um formato
/// da v0.1 (R4.9).
ParsedStatement parseStatement(List<int> bytes) {
  final text = decodeStatementBytes(bytes);
  final hash = sha256.convert(bytes).toString();

  if (looksLikeOfx(text)) return _fromOfx(text, hash);

  final records = readCsv(text);
  if (records.isEmpty) {
    throw const UnsupportedStatementException('arquivo vazio');
  }
  final header = records.first.fields;
  if (isNubankCardHeader(header)) {
    final (lines, ignored) = parseNubankCardCsv(records);
    return _build(
      format: StatementFormat.nubankCardCsv,
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      hash: hash,
      lines: lines,
      ignored: ignored,
    );
  }
  if (isNubankAccountHeader(header)) {
    final (lines, ignored) = parseNubankAccountCsv(records);
    return _build(
      format: StatementFormat.nubankAccountCsv,
      institution: Institution.nubank,
      kind: AccountKind.checking,
      hash: hash,
      lines: lines,
      ignored: ignored,
    );
  }
  throw const UnsupportedStatementException(
    'formato não reconhecido: esperado CSV do Nubank ou OFX',
  );
}

ParsedStatement _fromOfx(String text, String hash) {
  final doc = OfxDocument(text);
  final (lines, ignored) = parseOfxTransactions(doc);
  return _build(
    format: StatementFormat.ofx,
    institution: detectOfxInstitution(doc),
    kind: doc.isCreditCard ? AccountKind.creditCard : AccountKind.checking,
    hash: hash,
    lines: lines,
    ignored: ignored,
    declaredStart: parseOfxDate(doc.leaf('DTSTART')),
    declaredEnd: parseOfxDate(doc.leaf('DTEND')),
    accountIdHint: doc.leaf('ACCTID'),
    ledgerBalanceCents: parseDecimalCents(
      doc.leaf('BALAMT', within: 'LEDGERBAL') ?? '',
    ),
  );
}

ParsedStatement _build({
  required StatementFormat format,
  required Institution institution,
  required AccountKind kind,
  required String hash,
  required List<ParsedLine> lines,
  required List<IgnoredLine> ignored,
  DateTime? declaredStart,
  DateTime? declaredEnd,
  String? accountIdHint,
  int? ledgerBalanceCents,
}) {
  DateTime? first;
  DateTime? last;
  for (final line in lines) {
    if (first == null || line.date.isBefore(first)) first = line.date;
    if (last == null || line.date.isAfter(last)) last = line.date;
  }
  return ParsedStatement(
    format: format,
    institution: institution,
    accountKind: kind,
    fileHash: hash,
    lines: List.unmodifiable(lines),
    ignored: List.unmodifiable(ignored),
    periodStart: declaredStart ?? first,
    periodEnd: declaredEnd ?? last,
    accountIdHint: accountIdHint,
    ledgerBalanceCents: ledgerBalanceCents,
  );
}
