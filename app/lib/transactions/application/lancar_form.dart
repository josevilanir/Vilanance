import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';

@immutable
class LancarForm {
  const LancarForm({
    required this.date,
    this.amountCents = 0,
    this.categoryId,
    this.categoryTouched = false,
    this.accountId,
    this.description = '',
    this.installments = 1,
    this.note = '',
    this.income = false,
    this.ownTransfer = false,
    this.errors = const [],
  });

  final int amountCents;
  final String? categoryId;

  final bool categoryTouched;

  final String? accountId;
  final DateTime date;
  final String description;
  final int installments;
  final String note;
  final bool income;
  final bool ownTransfer;
  final List<ManualEntryError> errors;

  bool get hasDetails =>
      description.trim().isNotEmpty ||
      note.trim().isNotEmpty ||
      installments > 1 ||
      ownTransfer;

  int get budgetImpactCents {
    if (ownTransfer) return 0;
    if (installments < 2) return amountCents;
    return splitIntoInstallments(amountCents, installments).first.amountCents;
  }

  LancarForm copyWith({
    int? amountCents,
    String? categoryId,
    bool clearCategory = false,
    bool? categoryTouched,
    String? accountId,
    DateTime? date,
    String? description,
    int? installments,
    String? note,
    bool? income,
    bool? ownTransfer,
    List<ManualEntryError>? errors,
  }) => LancarForm(
    amountCents: amountCents ?? this.amountCents,
    categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    categoryTouched: categoryTouched ?? this.categoryTouched,
    accountId: accountId ?? this.accountId,
    date: date ?? this.date,
    description: description ?? this.description,
    installments: installments ?? this.installments,
    note: note ?? this.note,
    income: income ?? this.income,
    ownTransfer: ownTransfer ?? this.ownTransfer,
    errors: errors ?? this.errors,
  );
}
