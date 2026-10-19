const _accents = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

final _spaces = RegExp(r'\s+');

/// Remove acentos de texto em português, preservando maiúsculas/minúsculas.
String removeAccents(String text) {
  final buffer = StringBuffer();
  for (final char in text.split('')) {
    final lower = char.toLowerCase();
    final plain = _accents[lower];
    if (plain == null) {
      buffer.write(char);
    } else {
      buffer.write(char == lower ? plain : plain.toUpperCase());
    }
  }
  return buffer.toString();
}

/// Minúsculas, sem acento e com espaços colapsados: forma para comparar textos.
String foldForMatching(String text) =>
    removeAccents(text).toLowerCase().replaceAll(_spaces, ' ').trim();
