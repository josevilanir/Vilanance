import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';

/// Mês gravado como inteiro `AAAAMM` (202610), ordenável e fácil de filtrar.
class YearMonthConverter extends TypeConverter<YearMonth, int> {
  const YearMonthConverter();

  @override
  YearMonth fromSql(int fromDb) => YearMonth(fromDb ~/ 100, fromDb % 100);

  @override
  int toSql(YearMonth value) => value.year * 100 + value.month;
}
