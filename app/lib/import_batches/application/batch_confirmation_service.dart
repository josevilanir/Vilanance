import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../budgets/data/budgets_repository.dart';
import '../../categories/data/categories_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../merchant_rules/data/merchant_rules_repository.dart';
import '../../months/application/month_status_service.dart';
import '../../people/application/share_transfer.dart';
import '../../people/data/people_repository.dart';
import '../../settings/data/settings_repository.dart';
import '../../transactions/application/transactions_service.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/import_batches_repository.dart';
import 'batch_reconciliation_service.dart';
import 'staged_batch.dart';

/// R10.8: como um teto fica se o lote for confirmado.
@immutable
class BudgetImpact {
  const BudgetImpact(this.categoryId, this.month, this.preview);

  final String categoryId;
  final YearMonth month;
  final BudgetPreview preview;
}

/// O resumo do que confirmar vai fazer (T05).
@immutable
class ConfirmationSummary {
  const ConfirmationSummary({
    required this.newCount,
    required this.mergedCount,
    required this.adjustments,
    required this.discardedCount,
    required this.addedCount,
    required this.newRules,
    required this.uncategorizedCount,
    required this.budgets,
    required this.months,
    required this.fileSpentCents,
    required this.inheritedShares,
  });

  /// Importados que não vieram de par.
  final int newCount;

  /// Unidos com lançamentos seus (R11.6).
  final int mergedCount;

  /// R11.7: "Ajuste de + R$ 2,50 em 3 lançamentos".
  final AmountAdjustments adjustments;
  final int discardedCount;

  /// R4.10: lançados dentro do recebimento.
  final int addedCount;

  /// R7.5.
  final List<RuleProposal> newRules;

  /// R7.4: vão para "Outros" ao confirmar.
  final int uncategorizedCount;
  final List<BudgetImpact> budgets;

  /// Status de cada mês do período depois da confirmação (R12).
  final Map<YearMonth, MonthCompleteness> months;

  final int fileSpentCents;

  final Map<String, List<PersonShare>> inheritedShares;
}

/// O que confirmar faz, calculado uma vez e usado tanto pela prévia do resultado
/// quanto pela gravação: a tela mostra exatamente o que será aplicado.
class _Plan {
  _Plan(this.staged, this.superseded, this.categoryFallback);

  final StagedBatch staged;

  /// R11.5: parcelas manuais irmãs de um parcelado que veio à vista, por id
  /// do importado que as absorve.
  final Map<String, List<TransactionRow>> superseded;

  /// R7.4: categoria de quem chega sem categoria, pelo tipo.
  final String Function(TransactionType) categoryFallback;

  late final Map<String, StagedPair> acceptedByImported = {
    for (final p in staged.accepted) p.imported.id: p,
  };

  late final Map<String, StagedPair> acceptedByManual = {
    for (final p in staged.accepted) p.manual.id: p,
    for (final MapEntry(:key, :value) in superseded.entries)
      for (final sibling in value) sibling.id: acceptedByImported[key]!,
  };

  /// R19.6/R19.5: as partes que cada importado terá depois de confirmar.
  Map<String, List<PersonShare>> newShares = const {};

  final Map<String, List<PersonShare>> inheritedShares = {};

  final Map<String, bool> carriedOneOff = {};

  /// R8.2: o grupo de cada parcela importada do lote.
  InstallmentGrouping? grouping;

  late final Map<String, TransactionRow> installmentRows = {
    for (final r in staged.included)
      if (r.installmentNumber != null) r.id: after(r)!,
  };

  late final Set<String> excludedIds = {for (final r in staged.excluded) r.id};
  late final Set<String> addedIds = {for (final r in staged.addedManuals) r.id};

  String finalCategoryId(TransactionRow imported) =>
      acceptedByImported[imported.id]?.manual.categoryId ??
      imported.categoryId ??
      categoryFallback(imported.type);

  /// A linha como ficará depois de confirmar, ou nula se for apagada.
  TransactionRow? after(TransactionRow r) {
    if (excludedIds.contains(r.id)) return null;
    if (addedIds.contains(r.id)) {
      return r.copyWith(recordStatus: RecordStatus.confirmed);
    }
    if (r.batchId == staged.batch.id) {
      final merged = acceptedByImported[r.id];
      final categoryId = finalCategoryId(r);
      final shares = newShares[r.id];
      return r.copyWith(
        recordStatus: RecordStatus.confirmed,
        cleanDescription: merged?.manual.cleanDescription,
        categoryId: Value(categoryId),
        othersCents: shares == null
            ? r.othersCents
            : shares.fold<int>(0, (sum, s) => sum + s.amountCents),
      );
    }
    final absorbedBy = acceptedByManual[r.id];
    if (absorbedBy != null) {
      return r.copyWith(
        reconciliationStatus: const Value(ReconciliationStatus.reconciled),
      );
    }
    return r;
  }
}

/// O resumo e a confirmação do lote (R4.4, R11.6, R7.5).
class BatchConfirmationService {
  BatchConfirmationService({
    required ImportBatchesRepository batches,
    required TransactionsRepository transactions,
    required PeopleRepository people,
    required CategoriesRepository categories,
    required MerchantRulesRepository merchantRules,
    required BudgetsRepository budgets,
    required SettingsRepository settings,
    required MonthStatusService monthStatus,
    required BatchReconciliationService reconciliation,
    required InTransaction inTransaction,
    required DateTime Function() clock,
    Uuid uuid = const Uuid(),
  }) : _batches = batches,
       _transactions = transactions,
       _people = people,
       _categories = categories,
       _merchantRules = merchantRules,
       _budgets = budgets,
       _settings = settings,
       _monthStatus = monthStatus,
       _reconciliation = reconciliation,
       _inTransaction = inTransaction,
       _clock = clock,
       _uuid = uuid;

  final ImportBatchesRepository _batches;
  final TransactionsRepository _transactions;
  final PeopleRepository _people;
  final CategoriesRepository _categories;
  final MerchantRulesRepository _merchantRules;
  final BudgetsRepository _budgets;
  final SettingsRepository _settings;
  final MonthStatusService _monthStatus;
  final BatchReconciliationService _reconciliation;
  final InTransaction _inTransaction;
  final DateTime Function() _clock;
  final Uuid _uuid;

  Future<ConfirmationSummary> summary(String batchId) async {
    final plan = await _plan(batchId);
    final staged = plan.staged;
    final newRows = [
      for (final r in staged.unpairedImported)
        if (r.includedInBatch) r,
    ];
    return ConfirmationSummary(
      newCount: newRows.length,
      mergedCount: staged.accepted.length,
      adjustments: summarizeAdjustments(staged.accepted.map((p) => p.pair)),
      discardedCount: staged.excluded.length,
      addedCount: staged.addedManuals.length,
      newRules: proposeLearnedRules(
        staged.accepted.map((p) => p.pair),
        await _merchantRules.userRules(),
      ),
      uncategorizedCount: newRows.where((r) => r.categoryId == null).length,
      budgets: await _budgetImpacts(plan),
      months: await _monthsAfter(staged),
      fileSpentCents: _fileSpentCents(plan),
      inheritedShares: Map.unmodifiable({
        for (final MapEntry(:key, :value) in plan.inheritedShares.entries)
          key: List<PersonShare>.unmodifiable(value),
      }),
    );
  }

  int _fileSpentCents(_Plan plan) {
    final byMonth = <YearMonth, List<LedgerEntry>>{};
    for (final r in plan.staged.included) {
      final after = toLedgerEntry(plan.after(r)!);
      (byMonth[after.competence] ??= []).add(after);
    }
    return byMonth.entries.fold(
      0,
      (sum, e) => sum + summarizeMonth(e.key, e.value).spentCents,
    );
  }

  /// "Confirmar e fechar período": tudo numa transação. O manual unido não é
  /// apagado: fica `reconciled`, fora das somas, apontando para o importado
  /// (R11.6), e volta no "Desfazer recebimento" (R11.11).
  Future<void> confirm(
    String batchId, {
    Set<String> keptManualIds = const {},
  }) => _inTransaction(() async {
    final plan = await _plan(batchId);
    final staged = plan.staged;
    final now = _clock();
    final rules = proposeLearnedRules(
      staged.accepted.map((p) => p.pair),
      await _merchantRules.userRules(),
    );

    await _transactions.deleteByIds(plan.excludedIds);
    for (final r in staged.included) {
      final after = plan.after(r)!;
      final pair = plan.acceptedByImported[r.id];
      await _transactions.update(
        r.id,
        TransactionsCompanion(
          recordStatus: const Value(RecordStatus.confirmed),
          statementId: Value(staged.batch.statementId),
          cleanDescription: Value(after.cleanDescription),
          categoryId: Value(after.categoryId),
          note: pair == null ? const Value.absent() : Value(pair.manual.note),
          reconciledWithId: Value(pair?.manual.id),
          pairKind: Value(pair?.pair.kind),
          pairDeclined: const Value(false),
          sharesOneOff: Value.absentIfNull(plan.carriedOneOff[r.id]),
        ),
      );
      final shares = plan.newShares[r.id];
      if (shares != null) await _people.replaceShares(r.id, shares);
    }
    for (final p in staged.accepted) {
      for (final m in [p.manual, ...?plan.superseded[p.imported.id]]) {
        await _transactions.updateReconciliation(
          m.id,
          status: ReconciliationStatus.reconciled,
          reconciledWithId: p.imported.id,
          pairKind: p.pair.kind,
        );
      }
    }
    for (final m in staged.notFoundOnConfirm) {
      if (plan.acceptedByManual.containsKey(m.id)) continue;
      await _transactions.updateReconciliation(
        m.id,
        status: keptManualIds.contains(m.id)
            ? ReconciliationStatus.awaiting
            : ReconciliationStatus.notFound,
      );
    }
    await _transactions.updateMany(
      plan.addedIds,
      const TransactionsCompanion(recordStatus: Value(RecordStatus.confirmed)),
    );
    for (final rule in rules) {
      await _merchantRules.insert(rule, now: now);
    }
    await _groupInstallments(plan);
    await _batches.update(
      staged.batch.id,
      ImportBatchesCompanion(
        status: const Value(BatchStatus.confirmed),
        confirmedAt: Value(now),
      ),
    );
  });

  Future<_Plan> _plan(String batchId) async {
    final staged = await _reconciliation.read(batchId);
    final superseded = <String, List<TransactionRow>>{};
    for (final p in staged.accepted) {
      final groupId = supersededInstallmentGroup(p.pair);
      if (groupId == null) continue;
      superseded[p.imported.id] = [
        for (final r in await _transactions.byInstallmentGroup(groupId))
          if (r.id != p.manual.id && (r.reconciliationStatus?.isOpen ?? false))
            r,
      ];
    }
    final systemIds = await _categories.systemIds();
    final plan = _Plan(
      staged,
      superseded,
      (type) => systemIds[uncategorizedFallback(type)]!,
    );
    plan.grouping = await _installmentGrouping(plan);
    plan.newShares = await _sharesAfter(plan);
    return plan;
  }

  /// R19.6, R19.5: as partes que cada importado terá ao confirmar.
  Future<Map<String, List<PersonShare>>> _sharesAfter(_Plan plan) async {
    final manualIds = {
      for (final p in plan.staged.accepted) ...[
        p.manual.id,
        for (final s in plan.superseded[p.imported.id] ?? <TransactionRow>[])
          s.id,
      ],
    };
    final byId = await _people.sharesByTransaction(manualIds);
    final result = <String, List<PersonShare>>{};
    for (final p in plan.staged.accepted) {
      final imported = p.imported;
      final settled = imported.copyWith(
        categoryId: Value(plan.finalCategoryId(imported)),
      );
      if (!canHoldShares(settled)) {
        if (isInvestmentCategory(settled.categoryId)) {
          result[imported.id] = const [];
          plan.carriedOneOff[imported.id] = false;
        }
        continue;
      }
      final manuals = [p.manual, ...?plan.superseded[imported.id]];
      final carried = carriedShares(
        manuals,
        byId,
        importedCents: imported.amountCents,
      );
      final isOneOff = manuals.any((m) => m.sharesOneOff);
      if (carried.isNotEmpty) {
        result[imported.id] = carried;
        plan.carriedOneOff[imported.id] = isOneOff;
      } else if (isOneOff && _takesShares(settled)) {
        plan.carriedOneOff[imported.id] = true;
      }
    }
    for (final MapEntry(:key, :value) in plan.installmentRows.entries) {
      final groupId = plan.grouping?.existing[key];
      if (groupId == null || plan.acceptedByImported.containsKey(key)) continue;
      final row = plan.staged.included.firstWhere((r) => r.id == key);
      if (!_takesShares(row)) continue;
      final previous = previousInstallment(
        await _transactions.byInstallmentGroup(groupId),
        value.installmentNumber!,
      );
      if (previous == null) continue;
      final shares = (await _people.sharesByTransaction({
        previous.id,
      }))[previous.id];
      if (shares == null) continue;
      result[key] = plan.inheritedShares[key] = shareForAmount(
        shares,
        fromCents: previous.amountCents,
        toCents: value.amountCents,
      );
    }
    return result;
  }

  bool _takesShares(TransactionRow row) =>
      row.othersCents == 0 && !row.sharesOneOff && canHoldShares(row);

  InstallmentGroupLine _groupLine(_Plan plan, TransactionRow r) =>
      InstallmentGroupLine(
        id: r.id,
        key: installmentGroupKey(
          accountId: plan.staged.batch.accountId!,
          cleanDescription: r.cleanDescription,
          installment: Installment(r.installmentNumber!, r.installmentTotal!),
          amountCents: r.amountCents,
        ),
        number: r.installmentNumber!,
      );

  Future<InstallmentGrouping?> _installmentGrouping(_Plan plan) async {
    final rows = plan.installmentRows;
    if (rows.isEmpty) return null;
    return assignInstallmentGroups(
      rows.values.map((r) => _groupLine(plan, r)),
      await _transactions.importedInstallmentGroups(
        plan.staged.batch.accountId!,
      ),
    );
  }

  /// R8.2: parcelas importadas ganham grupo, e o grupo de um lote anterior é
  /// reaproveitado quando a parcela seguinte chega.
  Future<void> _groupInstallments(_Plan plan) async {
    final grouping = plan.grouping;
    if (grouping == null) return;
    final accountId = plan.staged.batch.accountId!;
    final rows = plan.installmentRows;
    final assignment = {...grouping.existing};
    final groups = <InstallmentGroupsCompanion>[];
    for (final lineIds in grouping.created) {
      final first = rows[lineIds.first]!;
      final id = _uuid.v4();
      groups.add(
        InstallmentGroupsCompanion.insert(
          id: id,
          accountId: accountId,
          cleanDescription: first.cleanDescription,
          totalInstallments: first.installmentTotal!,
          installmentAmountCents: first.amountCents,
          purchaseDate: first.purchaseDate,
        ),
      );
      for (final lineId in lineIds) {
        assignment[lineId] = id;
      }
    }
    await _transactions.insertInstallmentGroups(groups);
    for (final MapEntry(:key, :value) in assignment.entries) {
      await _transactions.update(
        key,
        TransactionsCompanion(installmentGroupId: Value(value)),
      );
    }
  }

  /// R10.8: antes → depois de cada teto nos meses que o lote mexe, já sem
  /// contar duas vezes os manuais unidos e contando os "Não lançados".
  Future<List<BudgetImpact>> _budgetImpacts(_Plan plan) async {
    final budgets = await _budgets.all();
    final tracked = await _categories.trackedIds();
    final reference = (await _settings.get()).referenceIncomeCents;
    final months = <YearMonth>{
      for (final r in plan.staged.imported) r.competence,
      for (final r in plan.staged.addedManuals) r.competence,
      for (final p in plan.staged.accepted) p.manual.competence,
      for (final siblings in plan.superseded.values)
        for (final s in siblings) s.competence,
    };
    final impacts = <BudgetImpact>[];
    for (final month in months.toList()..sort()) {
      final rows = await _transactions.rowsIn(month);
      final before = summarizeMonth(month, rows.map(toLedgerEntry));
      final after = summarizeMonth(month, [
        for (final r in rows)
          if (plan.after(r) case final a?) toLedgerEntry(a),
      ]);
      for (final categoryId in tracked) {
        final budget = activeBudget(categoryId, month, budgets);
        if (budget == null) continue;
        final preview = BudgetPreview(
          evaluateBudget(
            budget,
            spentCents: before.spentIn(categoryId),
            monthIncomeCents: before.incomeCents,
            referenceIncomeCents: reference,
          ),
          evaluateBudget(
            budget,
            spentCents: after.spentIn(categoryId),
            monthIncomeCents: after.incomeCents,
            referenceIncomeCents: reference,
          ),
        );
        if (preview.before.spentCents == preview.after.spentCents &&
            preview.before.limitCents == preview.after.limitCents) {
          continue;
        }
        impacts.add(BudgetImpact(categoryId, month, preview));
      }
    }
    return impacts;
  }

  /// R12: o status de cada mês do período com este lote já contando.
  Future<Map<YearMonth, MonthCompleteness>> _monthsAfter(
    StagedBatch staged,
  ) async {
    final period = staged.period;
    final extra = [ConfirmedBatchPeriod(staged.batch.accountId!, period.end)];
    final result = <YearMonth, MonthCompleteness>{};
    for (
      var m = YearMonth.of(period.start);
      !m.isAfter(YearMonth.of(period.end));
      m = m.next
    ) {
      result[m] = await _monthStatus.completeness(
        m,
        today: _clock(),
        extraPeriods: extra,
      );
    }
    return result;
  }
}

final batchConfirmationServiceProvider = Provider((ref) {
  final db = ref.watch(appDatabaseProvider);
  return BatchConfirmationService(
    batches: ref.watch(importBatchesRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    people: ref.watch(peopleRepositoryProvider),
    categories: ref.watch(categoriesRepositoryProvider),
    merchantRules: ref.watch(merchantRulesRepositoryProvider),
    budgets: ref.watch(budgetsRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    monthStatus: ref.watch(monthStatusServiceProvider),
    reconciliation: ref.watch(batchReconciliationServiceProvider),
    inTransaction: db.transaction,
    clock: ref.watch(clockProvider),
  );
});
