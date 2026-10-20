import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../import_batches/data/import_batches_repository.dart';
import '../../merchant_rules/data/merchant_rules_repository.dart';
import '../data/transactions_repository.dart';

/// Roda [body] numa transação do banco: ou tudo, ou nada.
typedef InTransaction = Future<void> Function(Future<void> Function() body);

/// Edições de lançamentos confirmados (T03, T04). Toda regra de integridade
/// fica aqui, não na tela: R11 (nada conta duas vezes, manual nunca é
/// perdido) e o que só manual aberto pode mudar.
class TransactionsService {
  TransactionsService({
    required TransactionsRepository transactions,
    required ImportBatchesRepository batches,
    required AccountsRepository accounts,
    required MerchantRulesRepository merchantRules,
    required InTransaction inTransaction,
    required DateTime Function() clock,
  }) : _transactions = transactions,
       _batches = batches,
       _accounts = accounts,
       _merchantRules = merchantRules,
       _inTransaction = inTransaction,
       _clock = clock;

  final TransactionsRepository _transactions;
  final ImportBatchesRepository _batches;
  final AccountsRepository _accounts;
  final MerchantRulesRepository _merchantRules;
  final InTransaction _inTransaction;
  final DateTime Function() _clock;

  /// T03 seleção múltipla: trocar a categoria.
  Future<void> changeCategory(Set<String> ids, String categoryId) =>
      _transactions.updateMany(
        ids,
        TransactionsCompanion(categoryId: Value(categoryId)),
      );

  /// T03 seleção múltipla: "Entre contas" (R2.2) sai das somas.
  Future<void> markOwnTransfer(Set<String> ids) => _transactions.updateMany(
    ids,
    const TransactionsCompanion(ownTransfer: Value(true)),
  );

  /// T04: liga ou desliga "Transferência entre contas" (R2.2).
  Future<void> setOwnTransfer(String id, {required bool value}) => _transactions
      .update(id, TransactionsCompanion(ownTransfer: Value(value)));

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
    final trimmed = newDescription?.trim() ?? '';
    final newName = trimmed.isEmpty ? null : trimmed;
    final plan = planRecategorization(
      target: target,
      scope: scope,
      others: others,
      newCleanName: newName,
      newCategoryId: newCategoryId,
    );
    await _transactions.updateMany(
      plan.transactionIds,
      TransactionsCompanion(
        cleanDescription: Value.absentIfNull(newName),
        categoryId: Value.absentIfNull(newCategoryId),
      ),
    );
    if (plan.rule case final rule?) {
      await _merchantRules.insert(rule, now: _clock());
    }
  });

  /// T04: valor, data e conta só mudam em manual não conciliado. O bloqueio
  /// é aqui, não só na tela. A competência é recalculada (R1); mudar a conta
  /// refaz o estado inicial de conciliação (R9.4, "Mudar conta" do R11.8).
  Future<void> editManual(
    String id, {
    int? amountCents,
    DateTime? date,
    String? accountId,
  }) async {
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
    await _transactions.update(
      id,
      TransactionsCompanion(
        amountCents: amountCents == null
            ? const Value.absent()
            : Value(
                row.amountCents.isNegative
                    ? -amountCents.abs()
                    : amountCents.abs(),
              ),
        purchaseDate: Value(purchase),
        competence: Value(competenceOf(purchase, installment: installment)),
        accountId: account == null ? const Value.absent() : Value(account.id),
        reconciliationStatus: account == null
            ? const Value.absent()
            : Value(initialReconciliationStatus(account.kind)),
      ),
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
  Future<void> delete(Set<String> ids) => _inTransaction(() async {
    final importedIds = <String>{};
    for (final id in ids) {
      final row = await _transactions.byId(id);
      if (row?.origin == TransactionOrigin.imported) importedIds.add(id);
    }
    if (importedIds.isNotEmpty) await _releaseManualsOf(importedIds);
    await _transactions.deleteWithEmptyGroups(ids);
  });

  /// R11.10: devolve os manuais absorvidos por [importedIds] ao estado que a
  /// data deles pede no período do lote do importado.
  Future<void> _releaseManualsOf(Set<String> importedIds) async {
    for (final manual in await _transactions.manualsAbsorbedBy(importedIds)) {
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
    inTransaction: db.transaction,
    clock: ref.watch(clockProvider),
  );
});
