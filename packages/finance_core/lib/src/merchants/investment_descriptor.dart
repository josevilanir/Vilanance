import '../categories/system_category.dart';
import '../text/text_folding.dart';
import '../transactions/transaction_enums.dart';

const _bankTypes = {
  TransactionType.purchase,
  TransactionType.income,
  TransactionType.transferIn,
  TransactionType.transferOut,
};

const _move =
    r'(?:aplicacao|resgate)(?: automatic[oa])?(?: -)?(?: (?:de|da|do|em|na|no))?';
const _product =
    r'(?:rdb|cdb|nu reserva|caixinha(?: (?:do )?nubank)?|(?:bb )?rende facil)';

final _investment = RegExp(
  '^(?:$_move $_product|rdb|cdb|nu reserva|caixinha (?:do )?nubank|'
  r'(?:bb )?rende facil)\b',
);

SystemCategory? investmentCategoryFor(
  String description,
  TransactionType type,
  int amountCents,
) {
  if (!_bankTypes.contains(type)) return null;
  if (!_investment.hasMatch(foldForMatching(description))) return null;
  return investmentSide(type, amountCents);
}

SystemCategory investmentSide(TransactionType type, int amountCents) =>
    categoryNatureOf(amountCents: amountCents, type: type) ==
        CategoryNature.income
    ? SystemCategory.investmentWithdrawal
    : SystemCategory.investment;
