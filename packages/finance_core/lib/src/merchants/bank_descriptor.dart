typedef BankDescriptor = ({String text, bool isPerson});

const _stamp = r'\d{2}/\d{2} \d{2}:\d{2}';
const _cpfOrCnpj = r'(?:\d{11,14} )?';

final _cardPurchase = RegExp('^COMPRA COM CARTAO - $_stamp (.+)\$');
final _pixSent = RegExp('^PIX - ENVIADO - $_stamp (.+)\$');
final _pixReceived = RegExp('^PIX - RECEBIDO - $_stamp $_cpfOrCnpj(.+)\$');
final _pixReturned = RegExp(
  '^PIX-RECEBIMENTO DEVOLVIDO - $_stamp $_cpfOrCnpj(.+)\$',
);
final _stamped = RegExp(' - $_stamp .');
final _salary = RegExp(r'^PROVENTOS TED - \d+ \d+ \d{11,14} .+$');

/// R6.4.
BankDescriptor? parseBankDescriptor(String normalized) {
  final purchase = _cardPurchase.firstMatch(normalized);
  if (purchase != null) return (text: purchase.group(1)!, isPerson: false);

  final sent = _pixSent.firstMatch(normalized);
  if (sent != null) return (text: sent.group(1)!, isPerson: true);

  final received = _pixReceived.firstMatch(normalized);
  if (received != null) {
    return (text: 'PIX DE ${received.group(1)}', isPerson: true);
  }

  final returned = _pixReturned.firstMatch(normalized);
  if (returned != null) {
    return (text: 'PIX DEVOLVIDO A ${returned.group(1)}', isPerson: true);
  }

  if (_salary.hasMatch(normalized)) return (text: 'PROVENTOS', isPerson: true);
  return null;
}

/// R4.11: o texto traz a data e a hora da compra, então identifica uma só.
bool hasPurchaseStamp(String normalized) =>
    parseBankDescriptor(normalized) != null && _stamped.hasMatch(normalized);
