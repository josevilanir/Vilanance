import 'package:finance_core/finance_core.dart';
import 'package:meta/meta.dart';

/// Formatos aceitos na v0.1 (R4.9). PDF fica para a v0.2.
enum StatementFormat { nubankCardCsv, nubankAccountCsv, ofx }

/// Uma linha entendida do arquivo, já na convenção do app: centavos com sinal,
/// negativo = saída.
@immutable
class ParsedLine {
  const ParsedLine({
    required this.lineNumber,
    required this.date,
    required this.description,
    required this.amountCents,
    required this.type,
    this.installment,
    this.externalId,
  });

  /// Linha (CSV) ou posição do `<STMTTRN>` (OFX), a partir de 1.
  final int lineNumber;
  final DateTime date;

  /// Texto como veio do banco (descrição original, R6.1).
  final String description;
  final int amountCents;
  final TransactionType type;
  final Installment? installment;

  /// Identificador do banco (`FITID`, `Identificador`), quando houver.
  final String? externalId;
}

/// Linha que não foi entendida: nunca some em silêncio (R4.5).
@immutable
class IgnoredLine {
  const IgnoredLine(this.lineNumber, this.raw, this.reason);

  final int lineNumber;
  final String raw;
  final String reason;
}

@immutable
class ParsedStatement {
  const ParsedStatement({
    required this.format,
    required this.institution,
    required this.accountKind,
    required this.fileHash,
    required this.lines,
    required this.ignored,
    this.periodStart,
    this.periodEnd,
    this.accountIdHint,
    this.ledgerBalanceCents,
  });

  final StatementFormat format;

  /// Detectado pelo conteúdo (R4.2). [Institution.other] quando não deu para
  /// saber: o usuário escolhe a conta no wizard.
  final Institution institution;
  final AccountKind accountKind;

  /// SHA-256 dos bytes do arquivo (R5.1).
  final String fileHash;
  final List<ParsedLine> lines;
  final List<IgnoredLine> ignored;

  /// Período do lote: o declarado no arquivo (OFX) ou da primeira à última
  /// data lida. Nulo só quando nenhuma linha foi entendida.
  final DateTime? periodStart;
  final DateTime? periodEnd;

  /// Número da conta/cartão no arquivo (`ACCTID`), para casar com a conta.
  final String? accountIdHint;

  /// Saldo declarado no OFX (`LEDGERBAL`), para conferência.
  final int? ledgerBalanceCents;

  int get readCount => lines.length;

  int get ignoredCount => ignored.length;
}

/// O conteúdo não é de nenhum formato suportado (R4.2).
class UnsupportedStatementException implements Exception {
  const UnsupportedStatementException(this.message);

  final String message;

  @override
  String toString() => 'UnsupportedStatementException: $message';
}
