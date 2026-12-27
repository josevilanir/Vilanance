import 'package:finance_core/finance_core.dart' show removeAccents;

import '../text/amounts.dart';
import 'bank_notice.dart';

const _nubankPackage = 'com.nu.production';
const _bbPackage = 'br.com.bb.android';
const _maxLength = 1000;
const _maxMerchantLength = 60;

RegExp _pattern(String source) => RegExp(source, caseSensitive: false);

final _spaces = RegExp(r'\s+');
final _combiningMarks = RegExp('[\u0300-\u036f]');
final _money = _pattern(r'R\$\s*\d');
final _amount = _pattern(
  r'R\$\s*(\d{1,3}(?:\.\d{3}){1,3}|\d{1,9})(,\d{2})?(?![.,]?\d)',
);
final _balance = _pattern(
  r'\b(?:limite|saldo)\b[^$.!;]{0,40}R\$\s*\d[\d.,]{0,20}',
);
const _times = r'(?<![\w.,])(\d{1,2})\s*(?:x(?![a-z0-9])|vezes\b|parcelas\b)';
final _installments = _pattern(_times);
final _eachInstallment = _pattern(
  '$_times'
  r'(?:\s+sem\s+juros)?\s+de\s+'
  '${_amount.pattern}',
);
final _installmentWord = _pattern(r'\bparcelad[ao]\b');

final _purchaseWord = _pattern(r'\bcompra\b');
final _approvedWord = _pattern(r'(?<!\bpre[- ]?)\baprovad[ao]\b');
final _transferWord = _pattern(r'\b(?:pix|transferencia)\b');
final _sentWord = _pattern(
  r'\b(?:enviad[ao]|enviou|realizad[ao]|efetuad[ao]|feit[ao])\b',
);
final _scheduledWord = _pattern(r'\bagendad[ao]\b|\bsera(?:o)?\s+enviad');

final _refused = _pattern(
  r'\b(?:recusad|negad|estornad|cancelad)[ao]\b|\bestorno\b|\brecusamos\b'
  r'|\bnao\s+(?:foi\s+|pode\s+ser\s+)?'
  r'(?:aprovad|autorizad|enviad|realizad|efetuad|concluid)',
);
final _received = _pattern(r'\b(?:recebid[ao]|recebeu|recebemos)\b');
final _noise = _pattern(
  r'\b(?:fatura|limite|emprestimo|oferta|promocao|cashback|boleto|ganhe'
  r'|aproveite|parcele)\b|\bpre[- ]?aprovad',
);

final _purchasePlace = _pattern(r'\bem\s+|\bas\s+\d{1,2}[:h]\d{2}\s*,\s*');
final _recipient = _pattern(r'\bpara\s+');
final _merchantEnd = _pattern(
  r'\.(?=\s|$)|[!;]|,?\s+R\$'
  r'|\s+(?:para\s+o|para\s+seu|no|na|com\s+o)\s+(?:seu\s+)?'
  r'(?:cartao|ourocard)\b'
  r'|\s+(?:com\s+(?:o\s+)?)?cartao\s+(?:com\s+)?final\b'
  r'|\s+em\s+\d{1,2}(?:\s*(?:x|vezes|parcelas)\b|/)'
  r'|\s+(?:no\s+valor|no\s+dia|as\s+\d{1,2}[:h])\b'
  r'|\s+(?:seu|novo)\s+(?:limite|saldo)\b'
  r'|\s+(?:limite|saldo)(?=\s*:|\s+(?:disponivel|atual|restante)\b)'
  r'|\s+(?:foi|nao\s+foi)\b'
  r'|\s+(?:recusada|negada|cancelada|estornada|aprovada)\b',
);
final _notMerchant = _pattern(
  r'^(?:\d|(?:(?:o|a|seu|sua|um|uma)\s+)?(?:cartao|conta|ourocard)\b'
  r'|voce\b|(?:o|a|seu|sua)$)',
);
final _letter = _pattern('[a-z]');

typedef _Span = ({int start, int end});

BankNotice readBankNotice({
  required String package,
  required String title,
  required String text,
}) {
  if (package != _nubankPackage && package != _bbPackage) {
    return const IgnoredNotice();
  }
  final full = _normalize('$title. $text');
  final folded = removeAccents(full);
  if (!_money.hasMatch(folded)) return const IgnoredNotice();
  if (full.length > _maxLength) return const UnreadNotice();
  return _classify(full, folded, isNubank: package == _nubankPackage);
}

String _normalize(String raw) =>
    raw.replaceAll(_combiningMarks, '').replaceAll(_spaces, ' ').trim();

BankNotice _classify(String full, String folded, {required bool isNubank}) {
  final isPurchase =
      _purchaseWord.hasMatch(folded) && _approvedWord.hasMatch(folded);
  final isTransfer =
      !isPurchase &&
      _transferWord.hasMatch(folded) &&
      _sentWord.hasMatch(folded) &&
      !_scheduledWord.hasMatch(folded);
  final span = isPurchase
      ? _findMerchant(folded, _purchasePlace)
      : isTransfer
      ? _findMerchant(folded, _recipient)
      : null;
  final rest = span == null ? folded : _mask(folded, span.start, span.end);
  if (_refused.hasMatch(rest) || _received.hasMatch(rest)) {
    return const IgnoredNotice();
  }
  if (!isPurchase && !isTransfer) {
    return _noise.hasMatch(rest) ? const IgnoredNotice() : const UnreadNotice();
  }
  final charge = _readCharge(_maskBalances(rest));
  if (span == null || charge == null) return const UnreadNotice();
  return UnderstoodNotice(
    amountCents: charge.amountCents,
    installments: charge.installments,
    merchant: full.substring(span.start, span.end),
    kind: isTransfer
        ? BankNoticeKind.transferSent
        : _purchaseKind(rest, isNubank: isNubank),
  );
}

_Span? _findMerchant(String folded, RegExp prefix) {
  for (final match in prefix.allMatches(folded)) {
    final end = _merchantEnd.allMatches(folded, match.end).firstOrNull?.start;
    final name = folded.substring(match.end, end ?? folded.length).trimRight();
    if (name.length <= _maxMerchantLength &&
        _letter.hasMatch(name) &&
        !_notMerchant.hasMatch(name)) {
      return (start: match.end, end: match.end + name.length);
    }
  }
  return null;
}

String _mask(String text, int start, int end) =>
    text.replaceRange(start, end, '_' * (end - start));

String _maskBalances(String text) =>
    text.replaceAllMapped(_balance, (match) => '_' * match.group(0)!.length);

({int amountCents, int installments})? _readCharge(String text) {
  final counts = {
    for (final m in _installments.allMatches(text)) int.parse(m.group(1)!),
  };
  if (counts.length > 1 || counts.contains(0)) return null;
  if (counts.isEmpty && _installmentWord.hasMatch(text)) return null;
  final installments = counts.firstOrNull ?? 1;
  final each = _eachInstallment.firstMatch(text);
  final totals = _amounts(
    each == null ? text : _mask(text, each.start, each.end),
  );
  if (totals.length > 1) return null;
  final total = totals.firstOrNull ?? _totalFromEach(each, installments);
  if (total == null || total <= 0) return null;
  return (amountCents: total, installments: installments);
}

int? _totalFromEach(RegExpMatch? each, int installments) {
  if (each == null) return null;
  final cents = _toCents(each.group(2)!, each.group(3));
  return cents == null ? null : cents * installments;
}

Set<int?> _amounts(String text) => {
  for (final m in _amount.allMatches(text)) _toCents(m.group(1)!, m.group(2)),
};

int? _toCents(String units, String? fraction) =>
    parseDecimalCents('${units.replaceAll('.', '')}${fraction ?? ''}');

BankNoticeKind _purchaseKind(String text, {required bool isNubank}) {
  final folded = text.toLowerCase();
  if (folded.contains('debito')) return BankNoticeKind.debitPurchase;
  if (folded.contains('credito') || isNubank) {
    return BankNoticeKind.creditPurchase;
  }
  return BankNoticeKind.purchase;
}
