import '../calendar/calendar_date.dart';
import '../calendar/year_month.dart';
import '../installments/installment.dart';

/// R1: mês de competência de um lançamento.
///
/// R1.1/R1.2: o mês da data da compra (ou do lançamento, em conta corrente e
/// Carteira; no domínio as duas chegam como [purchaseDate]).
/// R1.3: a parcela `n` pertence ao mês `compra + (n − 1) meses`.
/// R1.4: sem data original no arquivo, [purchaseDate] é a data disponível.
YearMonth competenceOf(DateTime purchaseDate, {Installment? installment}) =>
    YearMonth.of(expectedChargeDate(purchaseDate, installment: installment));

/// Data em que a parcela `n` é esperada: `compra + (n − 1) meses` (R1.3).
/// Sem parcela, é a própria data da compra.
DateTime expectedChargeDate(DateTime purchaseDate, {Installment? installment}) {
  final date = purchaseDate.dateOnly;
  return installment == null ? date : date.addMonths(installment.number - 1);
}
