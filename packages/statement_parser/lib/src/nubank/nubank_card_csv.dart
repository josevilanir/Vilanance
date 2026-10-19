import 'package:finance_core/finance_core.dart';

import '../csv/csv_reader.dart';
import '../parsed_statement.dart';
import '../text/amounts.dart';
import '../text/dates.dart';

/// Cabeçalhos aceitos da fatura do cartão Nubank (com ou sem `category`).
bool isNubankCardHeader(List<String> header) {
  final columns = header.map(foldForMatching).toList();
  return columns.contains('date') &&
      columns.contains('title') &&
      columns.contains('amount');
}

/// Fatura do cartão Nubank: `date,title,amount`, data ISO, valor positivo =
/// cobrança. O sinal é invertido para a convenção do app (negativo = saída).
(List<ParsedLine>, List<IgnoredLine>) parseNubankCardCsv(
  List<CsvRecord> records,
) {
  final header = records.first.fields.map(foldForMatching).toList();
  final dateCol = header.indexOf('date');
  final titleCol = header.indexOf('title');
  final amountCol = header.indexOf('amount');
  final lines = <ParsedLine>[];
  final ignored = <IgnoredLine>[];

  for (final record in records.skip(1)) {
    final f = record.fields;
    if (f.length <=
        [dateCol, titleCol, amountCol].reduce((a, b) => a > b ? a : b)) {
      ignored.add(
        IgnoredLine(record.lineNumber, record.raw, 'colunas faltando'),
      );
      continue;
    }
    final date = parseIsoDate(f[dateCol]);
    final bankAmount = parseDecimalCents(f[amountCol]);
    final title = f[titleCol].trim();
    if (date == null) {
      ignored.add(IgnoredLine(record.lineNumber, record.raw, 'data inválida'));
      continue;
    }
    if (bankAmount == null) {
      ignored.add(IgnoredLine(record.lineNumber, record.raw, 'valor inválido'));
      continue;
    }
    if (title.isEmpty) {
      ignored.add(IgnoredLine(record.lineNumber, record.raw, 'sem descrição'));
      continue;
    }
    lines.add(
      ParsedLine(
        lineNumber: record.lineNumber,
        date: date,
        description: title,
        amountCents: -bankAmount,
        type: classifyCardLine(title, -bankAmount),
        installment: parseInstallment(title)?.installment,
      ),
    );
  }
  return (lines, ignored);
}

/// Tipo de uma linha de fatura de cartão (§5.2). [amountCents] já na
/// convenção do app.
TransactionType classifyCardLine(String description, int amountCents) {
  final text = foldForMatching(description);
  if (text.startsWith('pagamento recebido') ||
      text.startsWith('pagamento em ') ||
      text.contains('pagamento de fatura')) {
    return TransactionType.billPayment;
  }
  if (text.startsWith('iof')) return TransactionType.iof;
  const fees = ['juros', 'multa', 'anuidade', 'encargos', 'tarifa'];
  if (fees.any(text.startsWith)) return TransactionType.fee;
  if (amountCents > 0) return TransactionType.refund;
  return TransactionType.purchase;
}
