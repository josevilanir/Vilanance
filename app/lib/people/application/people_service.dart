import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/people_repository.dart';
import 'share_transfer.dart';

enum ShareRefusal {
  emptyName,
  duplicateName,
  notFound,
  ownTransfer,
  billPayment,
  income,
  notIncome,
  notRefund,
  reconciled,
  invalidSplit,
  investment,
}

class ShareRefusedException implements Exception {
  const ShareRefusedException(this.reason);

  final ShareRefusal reason;

  @override
  String toString() => 'ShareRefusedException(${reason.name})';
}

@immutable
class ShareChange {
  ShareChange({
    required this.transactionId,
    required List<PersonShare> before,
    required List<PersonShare> after,
    required this.amountCents,
    required this.oneOffBefore,
    required this.oneOffAfter,
  }) : before = List.unmodifiable(before),
       after = List.unmodifiable(after);

  final String transactionId;
  final List<PersonShare> before;
  final List<PersonShare> after;
  final int amountCents;
  final bool oneOffBefore;
  final bool oneOffAfter;
}

@immutable
class AssignResult {
  AssignResult(List<ShareChange> entries)
    : entries = List.unmodifiable(entries);

  final List<ShareChange> entries;
}

/// R19.8: o que "Não vou receber" mudou, para o desfazer devolver.
@immutable
class WaiveResult {
  WaiveResult({
    required this.personId,
    required this.waivedCents,
    required List<ShareChange> entries,
  }) : entries = List.unmodifiable(entries);

  final String personId;
  final int waivedCents;
  final List<ShareChange> entries;
}

/// R19: de quem é a compra, recebimento vinculado e saldo perdoado.
class PeopleService {
  PeopleService({
    required PeopleRepository people,
    required TransactionsRepository transactions,
    required DateTime Function() clock,
  }) : _people = people,
       _transactions = transactions,
       _clock = clock;

  final PeopleRepository _people;
  final TransactionsRepository _transactions;
  final DateTime Function() _clock;

  /// R19.11: o mesmo nome devolve a pessoa que já existe, desarquivada.
  Future<PersonRow> createPerson(String name) =>
      _transactions.atomically(() async {
        final clean = _cleanName(name);
        final key = normalizeDescription(clean);
        final same = [
          for (final p in await _people.all())
            if (normalizeDescription(p.name) == key) p,
        ];
        for (final p in same) {
          if (!p.archived) return p;
        }
        if (same.isNotEmpty) {
          await _people.unarchive(same.first.id);
          return (await _people.byId(same.first.id))!;
        }
        final id = await _people.create(name: clean, now: _clock());
        return (await _people.byId(id))!;
      });

  /// R19.11: o nome de outra pessoa, arquivada ou não, não se repete.
  Future<void> rename(String id, String name) =>
      _transactions.atomically(() async {
        final clean = _cleanName(name);
        if (await _people.byId(id) == null) {
          throw const ShareRefusedException(ShareRefusal.notFound);
        }
        final key = normalizeDescription(clean);
        for (final p in await _people.all()) {
          if (p.id != id && normalizeDescription(p.name) == key) {
            throw const ShareRefusedException(ShareRefusal.duplicateName);
          }
        }
        await _people.rename(id, clean);
      });

  Future<void> archive(String id) =>
      _transactions.atomically(() => _people.archive(id));

  Future<void> unarchive(String id) =>
      _transactions.atomically(() => _people.unarchive(id));

  /// R19.1, R19.5: lista vazia desmarca; [andNext] leva às parcelas seguintes.
  Future<AssignResult> assign(
    String transactionId,
    List<PersonShare> shares, {
    bool andNext = false,
  }) => _transactions.atomically(() async {
    final row = await _holder(transactionId);
    if (_isIncome(row)) throw const ShareRefusedException(ShareRefusal.income);
    if (!isValidSplit(row.amountCents, shares)) {
      throw const ShareRefusedException(ShareRefusal.invalidSplit);
    }
    final onlyThis =
        !andNext ||
        (shares.isEmpty && row.recordStatus == RecordStatus.staging);
    final changes = [
      await _change(
        row,
        shares,
        oneOff: row.installmentNumber == null ? row.sharesOneOff : onlyThis,
      ),
    ];
    if (andNext) changes.addAll(await _applyToNext(row, shares));
    return AssignResult(changes);
  });

  Future<void> undoAssign(AssignResult result) => _revert(result.entries);

  /// R19.4: o recebimento inteiro é da pessoa e abate a dívida dela.
  Future<void> linkPayment(String transactionId, String personId) =>
      _transactions.atomically(() async {
        final row = await _holder(transactionId);
        if (!_isIncome(row)) {
          throw const ShareRefusedException(ShareRefusal.notIncome);
        }
        if (await _people.byId(personId) == null) {
          throw const ShareRefusedException(ShareRefusal.notFound);
        }
        await _people.replaceShares(transactionId, [
          PersonShare(personId, row.amountCents),
        ]);
      });

  Future<void> unlinkPayment(String transactionId) =>
      _transactions.atomically(() async {
        final row = await _holder(transactionId);
        if (!_isIncome(row)) {
          throw const ShareRefusedException(ShareRefusal.notIncome);
        }
        await _people.replaceShares(transactionId, const []);
      });

  /// R19.8: devolve o saldo da pessoa ao dono, das compras mais novas.
  Future<WaiveResult> waive(
    String personId,
  ) => _transactions.atomically(() async {
    final entries = await _people.shareEntries();
    final changes = waiveBalance(personId, entries);
    final rows = {
      for (final r in await _transactions.byIds(changes.keys.toSet())) r.id: r,
    };
    final done = <ShareChange>[];
    var waived = 0;
    for (final e in entries) {
      final newShare = changes[e.entry.id];
      if (newShare == null) continue;
      final old = e.shares.firstWhere((s) => s.personId == personId);
      waived += newShare - old.amountCents;
      final after = [
        for (final s in e.shares)
          if (s.personId != personId)
            s
          else if (newShare != 0)
            PersonShare(personId, newShare),
      ];
      done.add(await _change(rows[e.entry.id]!, after, oneOff: true));
    }
    return WaiveResult(personId: personId, waivedCents: waived, entries: done);
  });

  /// R19.8: só devolve o que ficou como o perdão deixou.
  Future<void> undoWaive(WaiveResult result) => _revert(result.entries);

  /// R19.7: as partes da última compra dividida do mesmo lugar e conta.
  Future<List<PersonShare>> suggestRefundShares(String transactionId) async {
    final refund = await _transactions.byId(transactionId);
    if (refund == null) {
      throw const ShareRefusedException(ShareRefusal.notFound);
    }
    if (refund.type != TransactionType.refund) {
      throw const ShareRefusedException(ShareRefusal.notRefund);
    }
    final merchant = toLedgerEntry(refund).merchant;
    final sameLot = await _purchasesInLot(refund.batchId);
    final candidates = [
      for (final e in await _people.shareEntries())
        if (e.entry.accountId == refund.accountId &&
            e.entry.merchant == merchant &&
            e.entry.amountCents.isNegative &&
            !e.entry.purchaseDate.isAfter(refund.purchaseDate) &&
            (sideOf(e.entry) != LedgerSide.excluded ||
                sameLot.contains(e.entry.id)))
          e,
    ]..sort((a, b) => b.entry.purchaseDate.compareTo(a.entry.purchaseDate));
    if (candidates.isEmpty) return const [];
    final last = candidates.first;
    return rescaleShares(
      last.shares,
      fromCents: last.entry.amountCents,
      toCents: refund.amountCents,
    );
  }

  Future<Set<String>> _purchasesInLot(String? batchId) async {
    if (batchId == null) return const {};
    return {
      for (final r in await _transactions.byBatch(batchId))
        if (r.includedInBatch && _accepts(r)) r.id,
    };
  }

  String _cleanName(String name) {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) {
      throw const ShareRefusedException(ShareRefusal.emptyName);
    }
    return clean;
  }

  bool _isIncome(TransactionRow row) =>
      row.type == TransactionType.income ||
      row.type == TransactionType.transferIn;

  Future<TransactionRow> _holder(String id) async {
    final row = await _transactions.byId(id);
    if (row == null) throw const ShareRefusedException(ShareRefusal.notFound);
    if (row.ownTransfer) {
      throw const ShareRefusedException(ShareRefusal.ownTransfer);
    }
    if (row.type == TransactionType.billPayment) {
      throw const ShareRefusedException(ShareRefusal.billPayment);
    }
    if (isInvestmentCategory(row.categoryId)) {
      throw const ShareRefusedException(ShareRefusal.investment);
    }
    if (row.reconciliationStatus == ReconciliationStatus.reconciled) {
      throw const ShareRefusedException(ShareRefusal.reconciled);
    }
    return row;
  }

  Future<List<ShareChange>> _applyToNext(
    TransactionRow row,
    List<PersonShare> shares,
  ) async {
    final absorbed = row.origin == TransactionOrigin.manual
        ? const <TransactionRow>[]
        : await _transactions.manualsAbsorbedBy({row.id});
    return [
      for (final r in [row, ...absorbed])
        ...await _applyToLater(r, row.amountCents, shares),
    ];
  }

  Future<List<ShareChange>> _applyToLater(
    TransactionRow from,
    int fromCents,
    List<PersonShare> shares,
  ) async {
    final groupId = from.installmentGroupId;
    final number = from.installmentNumber;
    if (groupId == null || number == null) return const [];
    final changes = <ShareChange>[];
    for (final next in await _transactions.byInstallmentGroup(groupId)) {
      if ((next.installmentNumber ?? 0) <= number || !_accepts(next)) continue;
      changes.add(
        await _change(
          next,
          shareForAmount(
            shares,
            fromCents: fromCents,
            toCents: next.amountCents,
          ),
          oneOff: false,
        ),
      );
    }
    return changes;
  }

  Future<ShareChange> _change(
    TransactionRow row,
    List<PersonShare> shares, {
    required bool oneOff,
  }) async {
    final before = await _sharesOf(row.id);
    await _people.replaceShares(row.id, shares);
    await _setOneOff({row.id}, oneOff);
    return ShareChange(
      transactionId: row.id,
      before: before,
      after: shares,
      amountCents: row.amountCents,
      oneOffBefore: row.sharesOneOff,
      oneOffAfter: oneOff,
    );
  }

  Future<void> _revert(List<ShareChange> changes) =>
      _transactions.atomically(() async {
        for (final c in changes) {
          final row = await _transactions.byId(c.transactionId);
          if (row == null || !_accepts(row)) continue;
          if (row.amountCents != c.amountCents) continue;
          if (row.sharesOneOff != c.oneOffAfter) continue;
          if (!sameShares(await _sharesOf(row.id), c.after)) continue;
          await _people.replaceShares(row.id, c.before);
          await _setOneOff({row.id}, c.oneOffBefore);
        }
      });

  Future<List<PersonShare>> _sharesOf(String id) async =>
      (await _people.sharesByTransaction({id}))[id] ?? const [];

  Future<void> _setOneOff(Set<String> ids, bool value) => _transactions
      .updateMany(ids, TransactionsCompanion(sharesOneOff: Value(value)));

  bool _accepts(TransactionRow row) =>
      canHoldShares(row) &&
      row.reconciliationStatus != ReconciliationStatus.reconciled;
}

final peopleServiceProvider = Provider(
  (ref) => PeopleService(
    people: ref.watch(peopleRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);
