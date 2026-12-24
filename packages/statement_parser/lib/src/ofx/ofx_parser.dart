import 'package:finance_core/finance_core.dart';

import '../nubank/nubank_account_csv.dart';
import '../nubank/nubank_card_csv.dart';
import '../parsed_statement.dart';
import '../text/amounts.dart';
import '../text/dates.dart';
import 'bb_memo_date.dart';

bool looksLikeOfx(String text) {
  final head = text.trimLeft().toUpperCase();
  return head.startsWith('OFXHEADER') || head.contains('<OFX>');
}

/// Conteúdo do OFX. Funciona com SGML (v1, tags folha sem fechamento) e XML
/// (v2), porque um valor folha é lido só até o próximo `<` ou quebra de linha.
class OfxDocument {
  OfxDocument(String text) : _text = text, _upper = text.toUpperCase();

  final String _text;
  final String _upper;

  bool get isCreditCard =>
      _upper.contains('<CREDITCARDMSGSRSV1>') || _upper.contains('<CCSTMTRS>');

  String? leaf(String tag, {String? within}) {
    final scope = within == null ? _text : _block(within) ?? '';
    return leafIn(scope, tag);
  }

  List<String> transactionBlocks() => RegExp(
    r'<STMTTRN>(.*?)(?=</STMTTRN>|<STMTTRN>|</BANKTRANLIST>)',
    caseSensitive: false,
    dotAll: true,
  ).allMatches(_text).map((m) => m.group(1)!).toList();

  String? _block(String tag) => RegExp(
    '<$tag>(.*?)</$tag>',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(_text)?.group(1);
}

String? leafIn(String scope, String tag) {
  final value = RegExp(
    '<$tag>([^<\\r\\n]*)',
    caseSensitive: false,
  ).firstMatch(scope)?.group(1)?.trim();
  return value == null || value.isEmpty ? null : value;
}

/// R4.2: banco pelo `BANKID`/`FID` (260 Nubank, 001 BB) ou pelo nome no `ORG`.
Institution detectOfxInstitution(OfxDocument doc) {
  final ids = [
    doc.leaf('BANKID'),
    doc.leaf('FID'),
  ].whereType<String>().map(int.tryParse).toSet();
  final org = foldForMatching(doc.leaf('ORG') ?? '');
  if (ids.contains(260) ||
      org.contains('nu pagamentos') ||
      org.contains('nubank')) {
    return Institution.nubank;
  }
  if (ids.contains(1) || org.contains('banco do brasil')) {
    return Institution.bancoDoBrasil;
  }
  return Institution.other;
}

const _balanceMarkers = [
  'saldo anterior',
  's a l d o',
  'saldo do dia',
  'saldo final',
];

(List<ParsedLine>, List<IgnoredLine>) parseOfxTransactions(OfxDocument doc) {
  final lines = <ParsedLine>[];
  final ignored = <IgnoredLine>[];
  final blocks = doc.transactionBlocks();
  final isBbAccount =
      !doc.isCreditCard &&
      detectOfxInstitution(doc) == Institution.bancoDoBrasil;

  for (var i = 0; i < blocks.length; i++) {
    final block = blocks[i];
    final position = i + 1;
    final raw = block.replaceAll(RegExp(r'\s+'), ' ').trim();
    final posted = parseOfxDate(leafIn(block, 'DTPOSTED'));
    final date = isBbAccount && posted != null
        ? bbPurchaseDate(leafIn(block, 'MEMO'), posted)
        : posted;
    final amount = parseDecimalCents(leafIn(block, 'TRNAMT') ?? '');
    final description = _description(block);
    if (date == null) {
      ignored.add(IgnoredLine(position, raw, 'data inválida'));
      continue;
    }
    if (amount == null) {
      ignored.add(IgnoredLine(position, raw, 'valor inválido'));
      continue;
    }
    if (_balanceMarkers.any(foldForMatching(description).startsWith)) {
      ignored.add(IgnoredLine(position, raw, 'linha de saldo'));
      continue;
    }
    if (amount == 0) {
      ignored.add(IgnoredLine(position, raw, 'valor zero'));
      continue;
    }
    lines.add(
      ParsedLine(
        lineNumber: position,
        date: date,
        description: description,
        amountCents: amount,
        type: doc.isCreditCard
            ? classifyCardLine(description, amount)
            : isBbAccount
            ? _classifyBbLine(leafIn(block, 'NAME') ?? description, amount)
            : classifyAccountLine(description, amount),
        installment: parseInstallment(description)?.installment,
        externalId: leafIn(block, 'FITID'),
      ),
    );
  }
  return (lines, ignored);
}

TransactionType _classifyBbLine(String name, int amountCents) {
  if (amountCents > 0 && foldForMatching(name).startsWith('proventos')) {
    return TransactionType.income;
  }
  return classifyAccountLine(name, amountCents);
}

/// `NAME` e `MEMO` juntos quando trazem informações diferentes (o BB põe o
/// tipo em `NAME` e o favorecido em `MEMO`); se um contém o outro, fica o maior.
String _description(String block) {
  final name = leafIn(block, 'NAME');
  final memo = leafIn(block, 'MEMO');
  if (name == null) return memo ?? '';
  if (memo == null) return name;
  final foldedName = foldForMatching(name);
  final foldedMemo = foldForMatching(memo);
  if (foldedMemo.contains(foldedName)) return memo;
  if (foldedName.contains(foldedMemo)) return name;
  return '$name - $memo';
}
