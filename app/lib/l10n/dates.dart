import 'package:finance_core/finance_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Datas em pt-BR. As datas do banco são UTC à meia-noite (dia civil); são
/// formatadas pelos campos, sem `toLocal()`.
const _locale = 'pt_BR';

/// Carrega os nomes de mês e de dia. Chamar uma vez antes do `runApp` (e no
/// `setUpAll` dos testes de widget).
Future<void> initDateFormats() => initializeDateFormatting(_locale);

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// "Outubro 2026"
String monthTitle(YearMonth m) =>
    _capitalize(DateFormat('MMMM y', _locale).format(m.firstDay));

String monthHeading(YearMonth m, {required int currentYear}) =>
    m.year == currentYear ? _capitalize(monthName(m)) : monthTitle(m);

/// "outubro"
String monthName(YearMonth m) => DateFormat('MMMM', _locale).format(m.firstDay);

/// "out"
String monthShort(YearMonth m) =>
    DateFormat('MMM', _locale).format(m.firstDay).replaceAll('.', '');

/// "Out 2026"
String monthShortTitle(YearMonth m) =>
    _capitalize('${monthShort(m)} ${m.firstDay.year}');

/// "12/10"
String dayMonth(DateTime d) => DateFormat('dd/MM', _locale).format(d);

/// "12/10/2026"
String fullDate(DateTime d) => DateFormat('dd/MM/y', _locale).format(d);

/// "Segunda, 12 de outubro"
String weekdayDate(DateTime d) => _capitalize(
  DateFormat("EEEE, d 'de' MMMM", _locale).format(d),
).replaceAll('-feira', '');
