/// Leitura de faturas e extratos (CSV/OFX) do Nubank e do Banco do Brasil.
///
/// Dart puro: sem Flutter, sem banco, sem I/O. Recebe bytes, devolve
/// [ParsedStatement].
library;

export 'src/parsed_statement.dart';
export 'src/statement_reader.dart' show parseStatement;
export 'src/text/amounts.dart' show parseDecimalCents;
export 'src/notifications/bank_notice.dart';
export 'src/notifications/bank_notice_reader.dart' show readBankNotice;
export 'src/notifications/notice_fingerprint.dart';
