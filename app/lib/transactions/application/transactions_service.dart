import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../import_batches/data/import_batches_repository.dart';
import '../../merchant_rules/data/merchant_rules_repository.dart';
import '../../people/data/people_repository.dart';
import '../data/transactions_repository.dart';

/// Roda [body] numa transação do banco: ou tudo, ou nada.
typedef InTransaction = Future<void> Function(Future<void> Function() body);

@immutable
class DeletedTransactions {
  DeletedTransactions({
    required List<TransactionRow> rows,
    required List<InstallmentGroupRow> groups,
    required List<TransactionRow> releasedManuals,
    List<TransactionShareRow> shares = const [],
  }) : rows = List.unmodifiable(rows),
       groups = List.unmodifiable(groups),
       releasedManuals = List.unmodifiable(releasedManuals),
       shares = List.unmodifiable(shares);

  final List<TransactionRow> rows;
  final List<InstallmentGroupRow> groups;
  final List<TransactionRow> releasedManuals;

  /// R9.13: as partes de [rows], lidas antes de apagar (o banco as leva junto).
  final List<TransactionShareRow> shares;
}

@immutable
class OwnTransferChange {
  OwnTransferChange({
    required this.transactionId,
    required this.amountCents,
    required this.sharesOneOff,
    required List<TransactionShareRow> shares,
  }) : shares = List.unmodifiable(shares);

  final String transactionId;
  final int amountCents;
  final bool sharesOneOff;
  final List<TransactionShareRow> shares;
}

class SharedInvestmentException implements Exception {
  const SharedInvestmentException();

  @override
  String toString() => 'SharedInvestmentException';
}

/// Edições de lançamentos confirmados (T03, T04). Toda regra de integridade
/// fica aqui, não na tela: R11 (nada conta duas vezes, manual nunca é
/// perdido) e o que só manual aberto pode mudar.
class TransactionsService {
  TransactionsService({
    required TransactionsRepository transactions,
    required ImportBatchesRepository batches,
    required AccountsRepository accounts,
    required MerchantRulesRepository merchantRules,
    required PeopleRepository people,
    required InTransaction inTransaction,
    required DateTime Function() clock,
  }) : _transactions = transactions,
       _people = people,
       _batches = batches,
       _accounts = accounts,
       _merchantRules = merchantRules,
       _inTransaction = inTransaction,
       _clock = clock;

  final TransactionsRepository _transactions;
  final ImportBatchesRepository _batches;
  final AccountsRepository _accounts;
  final MerchantRulesRepository _merchantRules;
  final PeopleRepository _people;
  final InTransaction _inTransaction;
  final DateTime Function() _clock;

  /// T03 seleção múltipla: trocar a categoria.
  Future<void> changeCategory(Set<String> ids, String categoryId) =>
      _inTransaction(() async {
        await _refuseSharedInvestment(ids, categoryId);
        await _transactions.updateMany(
          ids,
          TransactionsCompanion(categoryId: Value(categoryId)),
        );
      });

  Future<void> _refuseSharedInvestment(
    Set<String> ids,
    String? categoryId,
  ) async {
    if (!isInvestmentCategory(categoryId)) return;
    if ((await _people.sharesOf(ids)).isNotEmpty) {
      throw const SharedInvestmentException();
    }
  }

  Future<Set<String>> _leavingKeptManuals(
    String targetId,
    Set<String> ids,
    String? categoryId,
  ) async {
    if (!isInvestmentCategory(categoryId)) return ids;
    final shared = {
      for (final s in await _people.sharesOf(ids)) s.transactionId,
    };
    final kept = {
      for (final row in await _transactions.byIds(shared))
        if (row.id != targetId &&
            row.reconciliationStatus == ReconciliationStatus.reconciled)
          row.id,
    };
    return ids.difference(kept);
  }

  /// T03 seleção múltipla: "Entre contas" (R2.2) sai das somas e das partes (R19.3).
  Future<void> markOwnTransfer(Set<String> ids) => _inTransaction(() async {
    await _transactions.updateMany(
      ids,
      const TransactionsCompanion(ownTransfer: Value(true)),
    );
    await _people.removeShares(ids);
  });

  /// T04: liga ou desliga "Transferência entre contas" (R2.2).
  Future<OwnTransferChange?> setOwnTransfer(
    String id, {
    required bool value,
  }) async {
    OwnTransferChange? change;
    await _inTransaction(() async {
      final row = await _transactions.byId(id);
      final shares = value
          ? await _people.sharesOf({id})
          : const <TransactionShareRow>[];
      await _transactions.update(
        id,
        TransactionsCompanion(ownTransfer: Value(value)),
      );
      if (!value) return;
      await _people.removeShares({id});
      if (row == null || shares.isEmpty) return;
      change = OwnTransferChange(
        transactionId: id,
        amountCents: row.amountCents,
        sharesOneOff: row.sharesOneOff,
        shares: shares,
      );
    });
    return change;
  }

  Future<void> undoOwnTransfer(OwnTransferChange change) =>
      _inTransaction(() async {
        final id = change.transactionId;
        final row = await _transactions.byId(id);
        if (row == null ||
            row.amountCents != change.amountCents ||
            row.sharesOneOff != change.sharesOneOff ||
            row.reconciliationStatus == ReconciliationStatus.reconciled ||
            (await _people.sharesOf({id})).isNotEmpty) {
          return;
        }
        await _transactions.update(
          id,
          const TransactionsCompanion(ownTransfer: Value(false)),
        );
        if (isInvestmentCategory(row.categoryId)) return;
        await _people.restoreShares(change.shares);
      });

  /// T04: observação; vazia apaga.
  Future<void> setNote(String id, String note) => _transactions.update(
    id,
    TransactionsCompanion(
      note: Value(note.trim().isEmpty ? null : note.trim()),
    ),
  );

  /// D01: quantos lançamentos "Todos" alcança (R7.2).
  Future<int> countSameMerchant(String id) async {
    final (target, others) = await _sameMerchant(id);
    return countAffectedByAll(target, others);
  }

  /// T04 + D01 (R7.2): novo nome e/ou categoria, no alcance escolhido. "Este
  /// e os próximos" e "Todos" criam regra do usuário (R7.3).
  Future<void> recategorize(
    String id, {
    required ApplyScope scope,
    String? newDescription,
    String? newCategoryId,
  }) => _inTransaction(() async {
    final (target, others) = await _sameMerchant(id);
    final newName = _newName(newDescription);
    final plan = planRecategorization(
      target: target,
      scope: scope,
      others: others,
      newCleanName: newName,
      newCategoryId: newCategoryId,
    );
    final ids = await _leavingKeptManuals(
      id,
      plan.transactionIds,
      newCategoryId,
    );
    await _refuseSharedInvestment(ids, newCategoryId);
    await _transactions.updateMany(
      ids,
      TransactionsCompanion(
        cleanDescription: Value.absentIfNull(newName),
        categoryId: Value.absentIfNull(newCategoryId),
      ),
    );
    if (plan.rule case final rule?) await addRule(rule);
  });

  /// T04: valor, data e conta só mudam em manual não conciliado. O bloqueio
  /// é aqui, não só na tela. A competência é recalculada (R1); mudar a conta
  /// refaz o estado inicial de conciliação (R9.4, "Mudar conta" do R11.8).
  Future<void> editManual(
    String id, {
    int? amountCents,
    DateTime? date,
    String? accountId,
  }) => _inTransaction(() async {
    final row = await _transactions.byId(id);
    if (row == null) throw StateError('Lançamento $id não existe');
    if (row.origin != TransactionOrigin.manual ||
        row.reconciliationStatus == ReconciliationStatus.reconciled) {
      throw StateError(
        'Só lançamento manual não conciliado muda valor, data ou conta',
      );
    }
    final purchase = date == null
        ? row.purchaseDate
        : DateTime.utc(date.year, date.month, date.day);
    final installment = row.installmentNumber == null
        ? null
        : Installment(row.installmentNumber!, row.installmentTotal!);
    final account = accountId == null ? null : await _accounts.byId(accountId);
    if (accountId != null && account == null) {
      throw StateError('Conta $accountId não existe');
    }
    final newCents = amountCents == null
        ? row.amountCents
        : (row.amountCents.isNegative ? -amountCents.abs() : amountCents.abs());
    await _transactions.update(
      id,
      TransactionsCompanion(
        amountCents: Value(newCents),
        purchaseDate: Value(purchase),
        competence: Value(competenceOf(purchase, installment: installment)),
        accountId: account == null ? const Value.absent() : Value(account.id),
        reconciliationStatus: account == null
            ? const Value.absent()
            : Value(initialReconciliationStatus(account.kind)),
      ),
    );
    await _rescaleShares(id, from: row.amountCents, to: newCents);
  });

  /// R19.6: valor novo, mesma proporção; o resto fica com o dono.
  Future<void> _rescaleShares(
    String id, {
    required int from,
    required int to,
  }) async {
    if (from == to) return;
    final shares = (await _people.sharesByTransaction({id}))[id];
    if (shares == null) return;
    await _people.replaceShares(
      id,
      rescaleShares(shares, fromCents: from, toCents: to),
    );
  }

  /// R11.8 "Manter": o não encontrado volta a esperar a próxima fatura.
  Future<void> keepWaiting(String manualId) => _transactions
      .updateReconciliation(manualId, status: ReconciliationStatus.awaiting);

  /// R11.10 "Separar": desfaz o par. O manual volta a contar e a esperar; o
  /// importado continua. [id] pode ser de qualquer um dos dois lados.
  Future<void> separate(String id) => _inTransaction(() async {
    final row = await _transactions.byId(id);
    if (row == null) return;
    final importedId = row.origin == TransactionOrigin.imported
        ? row.id
        : row.reconciledWithId;
    if (importedId != null) await _releaseManualsOf({importedId});
  });

  /// Exclui [ids]. Um importado que tinha absorvido um manual devolve o
  /// manual (R11.10): ele volta a contar e a esperar conciliação, nunca some
  /// junto (invariante 2).
  Future<DeletedTransactions> delete(Set<String> ids) async {
    late final DeletedTransactions deleted;
    await _inTransaction(() async {
      final rows = await _transactions.byIds(ids);
      final groups = await _transactions.installmentGroupsByIds({
        for (final row in rows) ?row.installmentGroupId,
      });
      final importedIds = {
        for (final row in rows)
          if (row.origin == TransactionOrigin.imported) row.id,
      };
      final absorbed = await _transactions.manualsAbsorbedBy(importedIds);
      deleted = DeletedTransactions(
        shares: await _people.sharesOf(ids),
        rows: rows,
        groups: groups,
        releasedManuals: [
          for (final manual in absorbed)
            if (!ids.contains(manual.id)) manual,
        ],
      );
      if (importedIds.isNotEmpty) await _releaseManualsOf(importedIds);
      await _transactions.deleteWithEmptyGroups(ids);
    });
    return deleted;
  }

  Future<void> restore(DeletedTransactions deleted) => _inTransaction(() async {
    await _requireConfirmedBatches(deleted.rows);
    await _transactions.insertMissingInstallmentGroups(deleted.groups);
    await _transactions.insertRows(deleted.rows);
    await _awaitAgainWithoutImported(deleted.rows);
    final unpaired = await _pairAgain(deleted);
    await _people.restoreShares(deleted.shares);
    await _freeImportedOf(unpaired);
  });

  Future<void> _requireConfirmedBatches(List<TransactionRow> rows) async {
    final batchIds = {
      for (final row in rows)
        if (row.origin == TransactionOrigin.imported) row.batchId,
    };
    for (final id in batchIds) {
      final batch = id == null ? null : await _batches.byId(id);
      if (batch?.status != BatchStatus.confirmed) {
        throw StateError('Lote $id não está confirmado');
      }
    }
  }

  Future<void> _awaitAgainWithoutImported(List<TransactionRow> rows) async {
    for (final row in rows) {
      final importedId = row.reconciledWithId;
      if (row.origin != TransactionOrigin.manual || importedId == null) {
        continue;
      }
      if (await _transactions.byId(importedId) == null) {
        await _transactions.updateReconciliation(
          row.id,
          status: ReconciliationStatus.awaiting,
        );
      }
    }
  }

  Future<List<TransactionRow>> _pairAgain(DeletedTransactions deleted) async {
    final unpaired = <TransactionRow>[];
    for (final manual in deleted.releasedManuals) {
      final paired = await _transactions.pairIfUnpaired(
        manual.id,
        accountId: manual.accountId,
        status: manual.reconciliationStatus,
        reconciledWithId: manual.reconciledWithId,
        pairKind: manual.pairKind,
      );
      if (paired) continue;
      unpaired.add(manual);
      for (final row in deleted.rows) {
        if (row.reconciledWithId != manual.id) continue;
        await _transactions.update(
          row.id,
          const TransactionsCompanion(
            reconciledWithId: Value(null),
            pairKind: Value(null),
          ),
        );
      }
    }
    return unpaired;
  }

  Future<RuleProposal> proposeRule(
    String id, {
    String? newDescription,
    String? newCategoryId,
  }) async {
    final (target, others) = await _sameMerchant(id);
    return planRecategorization(
      target: target,
      scope: ApplyScope.thisAndFuture,
      others: others,
      newCleanName: _newName(newDescription),
      newCategoryId: newCategoryId,
    ).rule!;
  }

  Future<void> addRule(RuleProposal proposal) =>
      _merchantRules.insert(proposal, now: _clock());

  Future<CategoryNature?> sharedNature(Set<String> ids) async {
    final natures = {
      for (final row in await _transactions.byIds(ids))
        categoryNatureOf(amountCents: row.amountCents, type: row.type),
    };
    return natures.length == 1 ? natures.single : null;
  }

  /// R11.10: devolve os manuais absorvidos por [importedIds] ao estado que a
  /// data deles pede no período do lote do importado.
  Future<void> _releaseManualsOf(Set<String> importedIds) async {
    final manuals = await _transactions.manualsAbsorbedBy(importedIds);
    await _freeImportedOf(manuals);
    for (final manual in manuals) {
      final imported = await _transactions.byId(manual.reconciledWithId!);
      final batch = imported?.batchId == null
          ? null
          : await _batches.byId(imported!.batchId!);
      final start = batch?.periodStart;
      final end = batch?.periodEnd;
      final status = start == null || end == null
          ? ReconciliationStatus.awaiting
          : statusAfterUnpair(toManualEntry(manual), BatchPeriod(start, end));
      await _transactions.updateReconciliation(manual.id, status: status);
    }
  }

  /// R19.6, R11.10: o manual que se solta e tem partes leva as do importado
  /// que continua (e a marca "só esta"); sem partes, a marcação dele fica.
  /// [manuals] traz `reconciledWithId` de quando o par existia.
  Future<void> _freeImportedOf(List<TransactionRow> manuals) async {
    final shares = await _people.sharesByTransaction({
      for (final m in manuals) m.id,
    });
    final imported = {
      for (final m in manuals)
        if (shares.containsKey(m.id) && m.reconciledWithId != null)
          m.reconciledWithId!,
    };
    if (imported.isEmpty) return;
    await _people.removeShares(imported);
    await _transactions.updateMany(
      imported,
      const TransactionsCompanion(sharesOneOff: Value(false)),
    );
  }

  /// O alvo e os lançamentos com a mesma descrição normalizada (R7.2).
  Future<(RecategorizationTarget, List<RecategorizationTarget>)> _sameMerchant(
    String id,
  ) async {
    final row = await _transactions.byId(id);
    if (row == null) throw StateError('Lançamento $id não existe');
    final key = normalizeDescription(row.cleanDescription);
    final names = {
      for (final d in await _transactions.distinctDescriptions())
        if (normalizeDescription(d) == key) d,
    };
    final others = [
      for (final r in await _transactions.byDescriptions(names))
        if (r.id != id) _target(r),
    ];
    return (_target(row), others);
  }
}

String? _newName(String? description) {
  final trimmed = description?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

RecategorizationTarget _target(TransactionRow r) => RecategorizationTarget(
  id: r.id,
  cleanDescription: r.cleanDescription,
  originalDescription: r.originalDescription,
  status: r.recordStatus,
  batchId: r.batchId,
);

final transactionsServiceProvider = Provider((ref) {
  final db = ref.watch(appDatabaseProvider);
  return TransactionsService(
    transactions: ref.watch(transactionsRepositoryProvider),
    batches: ref.watch(importBatchesRepositoryProvider),
    accounts: ref.watch(accountsRepositoryProvider),
    merchantRules: ref.watch(merchantRulesRepositoryProvider),
    people: ref.watch(peopleRepositoryProvider),
    inTransaction: db.transaction,
    clock: ref.watch(clockProvider),
  );
});
