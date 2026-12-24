import '../installments/installment.dart';
import '../text/text_folding.dart';
import 'bank_descriptor.dart';

/// Prefixos de adquirentes e subadquirentes (R6.2). Lista expansível.
const acquirerPrefixes = [
  'MERCADOPAGO*',
  'MERCADOPAGO *',
  'IFD*',
  'PAG*',
  'MP*',
  'PG *',
  'EC *',
  'SUMUP *',
  'PICPAY*',
  'EBN*',
  'HTM*',
];

const _states = {
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', //
  'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', //
  'SP', 'SE', 'TO',
};

/// Cidades frequentes no fim da descrição de cartão. Lista expansível.
const _cities = [
  'SAO PAULO',
  'RIO DE JANEIRO',
  'BELO HORIZONTE',
  'BRASILIA',
  'SALVADOR',
  'FORTALEZA',
  'CURITIBA',
  'RECIFE',
  'PORTO ALEGRE',
  'GOIANIA',
  'CAMPINAS',
  'OSASCO',
  'BARUERI',
  'NITEROI',
  'FLORIANOPOLIS',
  'VITORIA',
  'MANAUS',
  'BELEM',
  'NATAL',
  'JOAO PESSOA',
  'MACEIO',
  'ARACAJU',
  'TERESINA',
  'SAO LUIS',
  'CUIABA',
  'CAMPO GRANDE',
  'SANTOS',
];

final _spaces = RegExp(r'\s+');

/// Forma canônica de uma descrição para comparar (regras, dedup R5.2):
/// maiúsculas, sem acento, espaços colapsados.
String normalizeDescription(String text) =>
    removeAccents(text).toUpperCase().replaceAll(_spaces, ' ').trim();

/// Remove prefixo de adquirente (`PAG*BARDOZE` → `BARDOZE`).
String stripAcquirerPrefix(String normalized) {
  for (final prefix in acquirerPrefixes) {
    if (normalized.startsWith(prefix)) {
      return normalized.substring(prefix.length).trim();
    }
  }
  return normalized;
}

/// Remove `BR`/`BRA`, cidade e UF do fim, preservando pelo menos uma palavra.
String stripTrailingLocation(String normalized) {
  var text = normalized;
  for (final country in [' BRA', ' BR']) {
    if (text.endsWith(country) && text.length > country.length) {
      text = text.substring(0, text.length - country.length).trimRight();
    }
  }
  final words = text.split(' ');
  if (words.length > 1 && _states.contains(words.last)) {
    words.removeLast();
    text = words.join(' ');
  }
  for (final city in _cities) {
    if (text.endsWith(' $city')) {
      text = text.substring(0, text.length - city.length - 1).trimRight();
      break;
    }
  }
  return text;
}

/// Núcleo do estabelecimento: normalizado, sem adquirente, sem parcela e sem
/// localização. É o texto comparado com as regras de sistema.
String merchantCore(String original) {
  final normalized = normalizeDescription(original);
  final descriptor = parseBankDescriptor(normalized);
  if (descriptor != null && descriptor.isPerson) return descriptor.text;
  var text = stripAcquirerPrefix(descriptor?.text ?? normalized);
  text = parseInstallment(text)?.descriptionWithoutMarker ?? text;
  text = text.replaceAll(RegExp(r'[*\-\s]+$'), '');
  return stripTrailingLocation(text);
}

/// Title Case em português: preposições e artigos curtos em minúsculas, exceto
/// na primeira palavra.
String toTitleCase(String text) {
  const lower = {'DE', 'DA', 'DO', 'DAS', 'DOS', 'E', 'EM', 'A', 'O'};
  final words = text.toLowerCase().split(' ').where((w) => w.isNotEmpty);
  var index = 0;
  return words
      .map((word) {
        final first = index++ == 0;
        if (!first && lower.contains(word.toUpperCase())) return word;
        return word[0].toUpperCase() + word.substring(1);
      })
      .join(' ');
}
