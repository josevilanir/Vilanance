import 'package:meta/meta.dart';

import '../accounts/account_kind.dart';
import '../calendar/calendar_date.dart';
import '../categories/system_category.dart';
import '../installments/installment.dart';
import 'transaction_enums.dart';

/// R9.4: como pagou define se o manual será conciliado.
ReconciliationStatus initialReconciliationStatus(AccountKind paidWith) =>
    paidWith == AccountKind.wallet
    ? ReconciliationStatus.none
    : ReconciliationStatus.awaiting;

/// R9.11: resultado da validação da data de um manual.
enum ManualDateCheck {
  ok,

  /// Data no futuro: bloqueada.
  future,

  /// Mês já completo: permitido, com aviso.
  completeMonthWarning,
}

ManualDateCheck checkManualDate(
  DateTime date, {
  required DateTime today,
  required bool monthIsComplete,
}) {
  if (date.dateOnly.isAfter(today.dateOnly)) return ManualDateCheck.future;
  return monthIsComplete
      ? ManualDateCheck.completeMonthWarning
      : ManualDateCheck.ok;
}

/// Erros de validação do "+ Lançar" (T06 Estados).
enum ManualEntryError { amountNotPositive, categoryMissing, futureDate }

/// T06: valor > 0, categoria obrigatória, data futura bloqueada.
List<ManualEntryError> validateManualEntry({
  required int amountCents,
  required String? categoryId,
  required DateTime date,
  required DateTime today,
}) => [
  if (amountCents <= 0) ManualEntryError.amountNotPositive,
  if (categoryId == null) ManualEntryError.categoryMissing,
  if (date.dateOnly.isAfter(today.dateOnly)) ManualEntryError.futureDate,
];

/// R9.3: descrição vazia vira o nome da categoria.
String manualDescription(String? typed, String categoryName) {
  final text = typed?.trim() ?? '';
  return text.isEmpty ? categoryName : text;
}

/// Uma parcela gerada pelo "+ Lançar" parcelado (R9.7).
@immutable
class ManualInstallment {
  const ManualInstallment(this.installment, this.amountCents);

  final Installment installment;

  /// Valor da parcela, com o sinal do lançamento.
  final int amountCents;
}

/// R9.7: divide o total em parcelas iguais; os centavos que sobram vão para a
/// primeira, para a soma bater exatamente com o total.
List<ManualInstallment> splitIntoInstallments(int totalCents, int count) {
  if (count < 2) {
    throw ArgumentError.value(count, 'count', 'parcelado exige 2 ou mais');
  }
  final sign = totalCents.sign;
  final total = totalCents.abs();
  final base = total ~/ count;
  final remainder = total - base * count;
  return [
    for (var n = 1; n <= count; n++)
      ManualInstallment(
        Installment(n, count),
        sign * (n == 1 ? base + remainder : base),
      ),
  ];
}

/// R3.3/R3.6/§6: só categoria de gasto acompanhável e acompanhada pode ter teto.
bool canHaveBudget({required bool tracked, required bool trackable}) =>
    tracked && trackable;

/// R3.6/§6: se a categoria de sistema aceita ser acompanhada.
bool isTrackable(SystemCategory? system, CategoryNature nature) =>
    nature == CategoryNature.expense && (system?.canBeTracked ?? true);
