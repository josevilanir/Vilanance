import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';

import '../../people/application/owner_choice.dart';
import '../data/transactions_repository.dart';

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
    this.owner = const OwnerMine(),
    this.ownerRefused = false,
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
  final OwnerChoice owner;
  final bool ownerRefused;
  final List<ManualEntryError> errors;

  bool get hasDetails =>
      description.trim().isNotEmpty ||
      note.trim().isNotEmpty ||
      installments > 1 ||
      ownTransfer ||
      effectiveOwner is! OwnerMine;

  OwnerChoice get effectiveOwner =>
      isInvestmentCategory(categoryId) ? const OwnerMine() : owner;

  bool get ownerFits =>
      amountCents == 0 ||
      effectiveOwner.sharesFor(amountCents).length ==
          effectiveOwner.personIds.length;

  bool get takesOwner =>
      !income && !ownTransfer && !isInvestmentCategory(categoryId);

  bool get showsOwnerProblem => ownerRefused && !ownerFits;

  int get budgetImpactCents {
    if (ownTransfer) return 0;
    final shares = effectiveOwner.sharesFor(amountCents);
    if (installments < 2) return amountCents - _sum(shares);
    final parts = [
      for (final p in splitIntoInstallments(amountCents, installments))
        p.amountCents,
    ];
    return parts.first - _sum(splitSharesAcross(shares, parts).first);
  }

  static int _sum(List<PersonShare> shares) =>
      shares.fold(0, (total, s) => total + s.amountCents);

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
    OwnerChoice? owner,
    bool? ownerRefused,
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
    owner: owner ?? this.owner,
    ownerRefused: ownerRefused ?? this.ownerRefused,
    errors: errors ?? this.errors,
  );
}
