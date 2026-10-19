import 'package:finance_core/finance_core.dart';

import '../csv/csv_reader.dart';
import '../parsed_statement.dart';
import '../text/amounts.dart';
import '../text/dates.dart';

bool isNubankAccountHeader(List<String> header) {
  final columns = header.map(foldForMatching).toList();
  return columns.contains('data') &&
      columns.contains('valor') &&
      columns.contains('identificador') &&
      columns.contains('descricao');
}

/// Extrato da conta Nubank: `Data,Valor,Identificador,Descrição`, data
/// `DD/MM/AAAA`, valor já com sinal (negativo = saída).
(List<ParsedLine>, List<IgnoredLine>) parseNubankAccountCsv(
  List<CsvRecord> records,
) {
  final header = records.first.fields.map(foldForMatching).toList();
  final dateCol = header.indexOf('data');
  final amountCol = header.indexOf('valor');
  final idCol = header.indexOf('identificador');
  final descCol = header.indexOf('descricao');
  final lastCol = [
    dateCol,
    amountCol,
    idCol,
    descCol,
  ].reduce((a, b) => a > b ? a : b);
  final lines = <ParsedLine>[];
  final ignored = <IgnoredLine>[];

  for (final record in records.skip(1)) {
    final f = record.fields;
    if (f.length <= lastCol) {
      ignored.add(
        IgnoredLine(record.lineNumber, record.raw, 'colunas faltando'),
      );
      continue;
    }
    final date = parseBrDate(f[dateCol]);
    final amount = parseDecimalCents(f[amountCol]);
    final description = f[descCol].trim();
    if (date == null) {
      ignored.add(IgnoredLine(record.lineNumber, record.raw, 'data inválida'));
      continue;
    }
    if (amount == null || amount == 0) {
      ignored.add(IgnoredLine(record.lineNumber, record.raw, 'valor inválido'));
      continue;
    }
    lines.add(
      ParsedLine(
        lineNumber: record.lineNumber,
        date: date,
        description: description,
        amountCents: amount,
        type: classifyAccountLine(description, amount),
        installment: parseInstallment(description)?.installment,
        externalId: f[idCol].trim().isEmpty ? null : f[idCol].trim(),
      ),
    );
  }
  return (lines, ignored);
}

/// Tipo de uma linha de extrato de conta corrente (§5.2), para Nubank e BB.
TransactionType classifyAccountLine(String description, int amountCents) {
  final text = foldForMatching(description);
  bool has(List<String> words) => words.any(text.contains);

  if (has([
    'pagamento de fatura',
    'pagto cartao',
    'pgto cartao',
    'pagamento cartao',
  ])) {
    return TransactionType.billPayment;
  }
  if (has(['iof'])) return TransactionType.iof;
  if (has(['tarifa', 'juros', 'encargos', 'cesta de servicos'])) {
    return TransactionType.fee;
  }
  if (has(['estorno', 'reembolso', 'devolucao'])) {
    return amountCents > 0 ? TransactionType.refund : TransactionType.purchase;
  }
  final isTransfer = has([
    'pix',
    'transferencia',
    'ted',
    'doc ',
    'aplicacao',
    'resgate',
  ]);
  if (amountCents > 0) {
    return isTransfer ? TransactionType.transferIn : TransactionType.income;
  }
  return isTransfer ? TransactionType.transferOut : TransactionType.purchase;
}
