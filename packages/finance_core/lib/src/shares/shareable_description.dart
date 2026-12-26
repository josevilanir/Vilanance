import '../categories/system_category.dart';
import '../merchants/merchant_normalizer.dart';
import '../merchants/merchant_rule.dart';
import '../transactions/transaction_enums.dart';

const _neutralPurchase = 'Compra';
const _neutralTransfer = 'Pix ou transferência';
const _neutralSlip = 'Boleto';

final _transferWords = RegExp(r'\b(PIX|TRANSFERENCIA|TED|DOC)\b');
final _slipWord = RegExp(r'\bBOLETO\b');
final _personalData = RegExp(
  r'•|\*{2,}|\d{3}\.\d{3}|\d{6,}|\bAGENCIA\b|\bCONTA:',
);
final _wordBreak = RegExp(r'[^A-Z0-9]+');

String shareableDescription({
  required String clean,
  required String? original,
  required TransactionType type,
  required Iterable<String> categoryNames,
}) {
  final text = normalizeDescription(clean);
  if (original != null && _comesFromBank(clean, original)) {
    if (_isTransfer(original, type)) return _neutralTransfer;
    if (_slipWord.hasMatch(normalizeDescription(original))) return _neutralSlip;
  }
  final isCategory = [
    ...categoryNames,
    for (final c in SystemCategory.values) c.label,
  ].any((name) => normalizeDescription(name) == text);
  return isCategory || _personalData.hasMatch(text) ? _neutralPurchase : clean;
}

bool _isTransfer(String original, TransactionType type) =>
    type == TransactionType.transferOut ||
    type == TransactionType.transferIn ||
    _transferWords.hasMatch(normalizeDescription(original));

bool _comesFromBank(String clean, String original) =>
    clean == resolveMerchant(original, const []).cleanName ||
    _words(original).containsAll(_words(clean));

Set<String> _words(String text) => {
  for (final word in normalizeDescription(text).split(_wordBreak))
    if (word.isNotEmpty) word,
};
