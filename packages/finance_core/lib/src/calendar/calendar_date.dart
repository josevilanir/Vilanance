/// Datas do domínio são dias de calendário, sem hora nem fuso.
///
/// Todo `DateTime` que entra no domínio passa por [CalendarDate.dateOnly], que o
/// fixa em meia-noite UTC; assim diferenças em dias nunca sofrem com horário de
/// verão nem com o fuso do aparelho.
extension CalendarDate on DateTime {
  DateTime get dateOnly => DateTime.utc(year, month, day);

  /// Diferença absoluta em dias de calendário entre esta data e [other].
  int daysApart(DateTime other) =>
      dateOnly.difference(other.dateOnly).inDays.abs();

  bool isSameDay(DateTime other) => daysApart(other) == 0;

  /// Soma [months] meses mantendo o dia; se o mês de destino for mais curto,
  /// usa o último dia dele (31/01 + 1 mês = 28 ou 29/02).
  DateTime addMonths(int months) {
    final monthIndex = year * 12 + (month - 1) + months;
    final targetYear = monthIndex ~/ 12;
    final targetMonth = monthIndex % 12 + 1;
    final lastDay = DateTime.utc(targetYear, targetMonth + 1, 0).day;
    return DateTime.utc(targetYear, targetMonth, day > lastDay ? lastDay : day);
  }
}
