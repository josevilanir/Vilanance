import 'package:meta/meta.dart';

import 'calendar_date.dart';

/// Um mês do calendário. É a unidade de competência (R1) e de teto (R10).
@immutable
class YearMonth implements Comparable<YearMonth> {
  YearMonth(this.year, this.month) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'deve estar entre 1 e 12');
    }
  }

  factory YearMonth.of(DateTime date) => YearMonth(date.year, date.month);

  /// Lê `2026-10` (o formato de [toString]); nulo se não for um mês válido.
  static YearMonth? tryParse(String? text) {
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(text ?? '');
    if (match == null) return null;
    final month = int.parse(match.group(2)!);
    if (month < 1 || month > 12) return null;
    return YearMonth(int.parse(match.group(1)!), month);
  }

  final int year;
  final int month;

  DateTime get firstDay => DateTime.utc(year, month);

  DateTime get lastDay => DateTime.utc(year, month + 1, 0);

  YearMonth addMonths(int months) {
    final index = year * 12 + (month - 1) + months;
    return YearMonth(index ~/ 12, index % 12 + 1);
  }

  YearMonth get previous => addMonths(-1);

  YearMonth get next => addMonths(1);

  bool contains(DateTime date) => date.year == year && date.month == month;

  bool isBefore(YearMonth other) => compareTo(other) < 0;

  bool isAfter(YearMonth other) => compareTo(other) > 0;

  /// O mês inteiro está coberto por um arquivo que vai até [coveredUntil] (R12).
  bool isCoveredBy(DateTime coveredUntil) =>
      !lastDay.isAfter(coveredUntil.dateOnly);

  @override
  int compareTo(YearMonth other) =>
      year != other.year ? year - other.year : month - other.month;

  @override
  bool operator ==(Object other) =>
      other is YearMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}
