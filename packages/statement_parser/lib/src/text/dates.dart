/// Data de calendário em UTC, ou nulo se dia/mês não existirem.
///
/// `DateTime` do Dart é leniente (31/02 vira 03/03); arquivo de banco com data
/// impossível tem que ir para os ignorados (R4.5), nunca virar outra data.
DateTime? strictDate(int year, int month, int day) {
  if (month < 1 || month > 12 || day < 1) return null;
  if (day > DateTime.utc(year, month + 1, 0).day) return null;
  return DateTime.utc(year, month, day);
}

final _iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final _br = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');

/// `2026-10-12`.
DateTime? parseIsoDate(String text) {
  final m = _iso.firstMatch(text.trim());
  if (m == null) return null;
  return strictDate(
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3)!),
  );
}

/// `12/10/2026`.
DateTime? parseBrDate(String text) {
  final m = _br.firstMatch(text.trim());
  if (m == null) return null;
  return strictDate(
    int.parse(m.group(3)!),
    int.parse(m.group(2)!),
    int.parse(m.group(1)!),
  );
}

/// `20261012`, `20261012143000[-3:BRT]`, `20261012143000.000` (OFX).
DateTime? parseOfxDate(String? text) {
  if (text == null || text.length < 8) return null;
  final digits = text.substring(0, 8);
  if (!RegExp(r'^\d{8}$').hasMatch(digits)) return null;
  return strictDate(
    int.parse(digits.substring(0, 4)),
    int.parse(digits.substring(4, 6)),
    int.parse(digits.substring(6, 8)),
  );
}
