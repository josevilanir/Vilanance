import 'package:finance_core/finance_core.dart';

String moneyText(int cents, {required bool discreet}) =>
    formatBrl(cents, discreet: discreet).replaceAll(' ', '\u00a0');

List<String> balanceLines(
  String name,
  PersonBalance balance, {
  required bool discreet,
}) {
  final PersonBalance(:dueCents, :futureCents, :totalCents) = balance;
  String state(int cents) {
    final value = moneyText(cents.abs(), discreet: discreet);
    if (cents > 0) return 'deve $value';
    return cents < 0 ? 'tem $value de crédito' : 'não deve nada';
  }

  String amount(int cents) {
    final value = moneyText(cents.abs(), discreet: discreet);
    return cents < 0 ? '$value de crédito' : value;
  }

  if (dueCents.sign * futureCents.sign < 0) {
    return [
      '$name ${state(dueCents)} até este mês',
      '$name ${state(futureCents)} em parcelas futuras',
    ];
  }
  return [
    '$name ${state(totalCents)}',
    if (futureCents != 0) ...[
      'Até este mês: ${amount(dueCents)}',
      'Em parcelas futuras: ${amount(futureCents)}',
    ],
  ];
}
