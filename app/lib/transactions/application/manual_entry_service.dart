import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../budgets/data/budgets_repository.dart';
import '../../categories/data/categories_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../merchant_rules/data/merchant_rules_repository.dart';
import '../../months/application/month_status_service.dart';
import '../../people/data/people_repository.dart';
import '../../settings/data/settings_repository.dart';
import '../data/transactions_repository.dart';

typedef MerchantReader =
    ({String cleanName, String? categoryId}) Function(String description);

/// O que a pessoa preencheu no + Lançar (T06).
@immutable
class ManualEntryDraft {
  const ManualEntryDraft({
    required this.amountCents,
    required this.categoryId,
    required this.accountId,
    required this.date,
    this.description,
    this.installments = 1,
    this.note,
    this.income = false,
    this.ownTransfer = false,
    this.batchId,
    this.shares = const [],
    this.rememberAccount = true,
  });

  /// Valor digitado, sempre positivo: o sinal sai de [income].
  final int amountCents;
  final String? categoryId;
  final String accountId;
  final DateTime date;
  final String? description;

  /// 1 = à vista; 2 ou mais = parcelado (R9.7, só em gasto).
  final int installments;
  final String? note;
  final bool income;
  final bool ownTransfer;

  /// R4.10 "Esqueceu algo?": lançado dentro do recebimento. Entra em staging no
  /// lote e segue o destino dele (confirmado, descartado ou desfeito).
  final String? batchId;

  /// R19.1: de quem é parte do valor total digitado, em módulo.
  final List<PersonShare> shares;

  final bool rememberAccount;

  /// R10.9: a parte que é sua, a que entra no teto.
  int get ownAmountCents =>
      amountCents - shares.fold(0, (sum, s) => sum + s.amountCents.abs());
}

sealed class ManualEntryResult {
  const ManualEntryResult();
}

/// Gravado. [ids] servem para o "Desfazer".
final class ManualEntrySaved extends ManualEntryResult {
  const ManualEntrySaved(this.ids, {required this.inCompleteMonth});

  final Set<String> ids;

  /// R9.11: a data caiu num mês já completo (gravado, com aviso).
  final bool inCompleteMonth;
}

final class ManualEntryRejected extends ManualEntryResult {
  const ManualEntryRejected(this.errors);

  final List<ManualEntryError> errors;
}

/// R9: o lançamento manual, do rascunho até as linhas no banco.
class ManualEntryService {
  ManualEntryService({
    required TransactionsRepository transactions,
    required PeopleRepository people,
    required AccountsRepository accounts,
    required CategoriesRepository categories,
    required SettingsRepository settings,
    required MerchantRulesRepository merchantRules,
    required BudgetsRepository budgets,
    required MonthStatusService monthStatus,
    required DateTime Function() clock,
    Uuid uuid = const Uuid(),
  }) : _transactions = transactions,
       _people = people,
       _accounts = accounts,
       _categories = categories,
       _settings = settings,
       _merchantRules = merchantRules,
       _budgets = budgets,
       _monthStatus = monthStatus,
       _clock = clock,
       _uuid = uuid;

  final TransactionsRepository _transactions;
  final PeopleRepository _people;
  final AccountsRepository _accounts;
  final CategoriesRepository _categories;
  final SettingsRepository _settings;
  final MerchantRulesRepository _merchantRules;
  final BudgetsRepository _budgets;
  final MonthStatusService _monthStatus;
  final DateTime Function() _clock;
  final Uuid _uuid;

  /// R9.2–R9.7 e R9.11. Confirmado na hora (R9.5): conta assim que grava.
  /// Dentro do recebimento (R4.10), fica em staging com o lote.
  Future<ManualEntryResult> save(ManualEntryDraft draft) async {
    final now = _clock();
    final errors = validateManualEntry(
      amountCents: draft.amountCents,
      categoryId: draft.categoryId,
      date: draft.date,
      today: now,
    );
    if (errors.isNotEmpty) return ManualEntryRejected(errors);
    if (draft.income && draft.installments > 1) {
      throw ArgumentError('Entrada não é parcelada (R9.7)');
    }
    if (draft.shares.isNotEmpty &&
        (draft.income ||
            draft.ownTransfer ||
            isInvestmentCategory(draft.categoryId))) {
      throw ArgumentError(
        'Só gasto tem partes de outras pessoas (R19.3, R15.6)',
      );
    }

    final account = await _accounts.byId(draft.accountId);
    if (account == null) {
      throw StateError('Conta ${draft.accountId} não existe');
    }
    final category = (await _categories.all()).firstWhere(
      (c) => c.id == draft.categoryId,
    );

    final purchase = DateTime.utc(
      draft.date.year,
      draft.date.month,
      draft.date.day,
    );
    final signed = draft.income ? draft.amountCents : -draft.amountCents;
    final description = manualDescription(draft.description, category.name);
    final note = (draft.note?.trim().isEmpty ?? true)
        ? null
        : draft.note!.trim();

    TransactionsCompanion row(
      int cents, {
      Installment? installment,
      String? groupId,
    }) => TransactionsCompanion.insert(
      id: _uuid.v4(),
      accountId: account.id,
      origin: TransactionOrigin.manual,
      purchaseDate: purchase,
      competence: competenceOf(purchase, installment: installment),
      cleanDescription: description,
      amountCents: cents,
      type: _typeOf(draft),
      categoryId: Value(category.id),
      ownTransfer: Value(draft.ownTransfer),
      installmentGroupId: Value(groupId),
      installmentNumber: Value(installment?.number),
      installmentTotal: Value(installment?.total),
      batchId: Value(draft.batchId),
      recordStatus: draft.batchId == null
          ? RecordStatus.confirmed
          : RecordStatus.staging,
      reconciliationStatus: Value(initialReconciliationStatus(account.kind)),
      note: Value(note),
      createdAt: now,
    );

    final totalShares = [
      for (final s in draft.shares)
        PersonShare(s.personId, -s.amountCents.abs()),
    ];
    if (totalShares.isNotEmpty && !isValidSplit(signed, totalShares)) {
      throw ArgumentError.value(draft.shares, 'shares', 'divisão inválida');
    }
    final sharesOfRow = <String, List<PersonShare>>{};
    final List<TransactionsCompanion> rows;
    InstallmentGroupsCompanion? group;
    if (draft.installments > 1) {
      final groupId = _uuid.v4();
      final parts = splitIntoInstallments(signed, draft.installments);
      rows = [
        for (final p in parts)
          row(p.amountCents, installment: p.installment, groupId: groupId),
      ];
      final perPart = splitSharesAcross(totalShares, [
        for (final p in parts) p.amountCents,
      ]);
      for (var i = 0; i < parts.length; i++) {
        sharesOfRow[rows[i].id.value] = perPart[i];
      }
      group = InstallmentGroupsCompanion.insert(
        id: groupId,
        accountId: account.id,
        cleanDescription: description,
        totalInstallments: draft.installments,
        installmentAmountCents: parts.last.amountCents,
        purchaseDate: purchase,
      );
    } else {
      rows = [row(signed)];
      sharesOfRow[rows.single.id.value] = totalShares;
    }

    return _transactions.atomically(() async {
      await _transactions.insertManual(rows, group: group);
      for (final MapEntry(:key, :value) in sharesOfRow.entries) {
        if (value.isNotEmpty) await _people.replaceShares(key, value);
      }
      if (draft.rememberAccount) {
        await _settings.update(
          AppSettingsCompanion(lastManualAccountId: Value(account.id)),
        );
      }
      final month = await _monthStatus.completeness(
        YearMonth.of(purchase),
        today: now,
      );
      return ManualEntrySaved({
        for (final r in rows) r.id.value,
      }, inCompleteMonth: month.status == MonthStatus.complete);
    });
  }

  /// "Desfazer" do aviso depois de salvar.
  Future<void> undo(Set<String> ids) =>
      _transactions.deleteWithEmptyGroups(ids);

  /// R9.8: a categoria que as regras dão para [description], se alguma der.
  Future<String?> suggestCategory(String description) async {
    if (description.trim().isEmpty) return null;
    return (await merchantReader())(description).categoryId;
  }

  Future<MerchantReader> merchantReader() async {
    final systemIds = await _categories.systemIds();
    final rules = [
      ...await _merchantRules.userRules(),
      ...toMerchantRules(systemMerchantRules, (c) => systemIds[c]!),
    ];
    final usable = {
      for (final c in await _categories.all())
        if (!c.archived && c.nature == CategoryNature.expense) c.id,
    };
    return (String description) {
      final resolved = resolveMerchant(description, rules);
      final categoryId = resolved.categoryId;
      return (
        cleanName: resolved.cleanName,
        categoryId: usable.contains(categoryId) ? categoryId : null,
      );
    };
  }

  /// R9.9: descrições já usadas.
  Future<List<String>> descriptionSuggestions(String prefix) =>
      prefix.trim().isEmpty
      ? Future.value(const [])
      : _transactions.descriptionSuggestions(prefix);

  /// R9.10 / R10.9: como o teto da categoria fica antes e depois de gastar
  /// [amountCents] em [date]. Nulo quando a categoria não tem teto no mês.
  Future<BudgetPreview?> preview({
    required String categoryId,
    required DateTime date,
    required int amountCents,
  }) async {
    final month = YearMonth.of(date);
    final budget = activeBudget(categoryId, month, await _budgets.all());
    if (budget == null) return null;
    final summary = summarizeMonth(month, await _transactions.ledgerFor(month));
    final settings = await _settings.get();
    return previewBudget(
      budget,
      spentCents: summary.spentIn(categoryId),
      spentDeltaCents: amountCents,
      monthIncomeCents: summary.incomeCents,
      referenceIncomeCents: settings.referenceIncomeCents,
    );
  }

  TransactionType _typeOf(ManualEntryDraft d) =>
      switch ((d.income, d.ownTransfer)) {
        (true, true) => TransactionType.transferIn,
        (false, true) => TransactionType.transferOut,
        (true, false) => TransactionType.income,
        (false, false) => TransactionType.purchase,
      };
}

final manualEntryServiceProvider = Provider(
  (ref) => ManualEntryService(
    transactions: ref.watch(transactionsRepositoryProvider),
    people: ref.watch(peopleRepositoryProvider),
    accounts: ref.watch(accountsRepositoryProvider),
    categories: ref.watch(categoriesRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    merchantRules: ref.watch(merchantRulesRepositoryProvider),
    budgets: ref.watch(budgetsRepositoryProvider),
    monthStatus: ref.watch(monthStatusServiceProvider),
    clock: ref.watch(clockProvider),
  ),
);
