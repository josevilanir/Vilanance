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
}

class ShareRefusedException implements Exception {
  const ShareRefusedException(this.reason);

  final ShareRefusal reason;

  @override
  String toString() => 'ShareRefusedException(${reason.name})';
}

/// R19.8: uma compra que o perdão mudou, com o estado em que ele a deixou.
@immutable
class WaivedEntry {
  const WaivedEntry({
    required this.transactionId,
    required this.before,
    required this.after,
    required this.amountCents,
    required this.oneOffBefore,
  });

  final String transactionId;
  final List<PersonShare> before;
  final List<PersonShare> after;
  final int amountCents;
  final bool oneOffBefore;
}

/// R19.8: o que "Não vou receber" mudou, para o desfazer devolver.
@immutable
class WaiveResult {
  WaiveResult({
    required this.personId,
    required this.waivedCents,
    required List<WaivedEntry> entries,
  }) : entries = List.unmodifiable(entries);

  final String personId;
  final int waivedCents;
  final List<WaivedEntry> entries;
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

  /// R19.1, R19.5: lista vazia desmarca; [andNext] leva às parcelas seguintes.
  Future<void> assign(
    String transactionId,
    List<PersonShare> shares, {
    bool andNext = false,
  }) => _transactions.atomically(() async {
    final row = await _holder(transactionId);
    if (_isIncome(row)) throw const ShareRefusedException(ShareRefusal.income);
    if (!isValidSplit(row.amountCents, shares)) {
      throw const ShareRefusedException(ShareRefusal.invalidSplit);
    }
    await _people.replaceShares(transactionId, shares);
    if (row.installmentGroupId != null) {
      await _setOneOff({transactionId}, !andNext);
    }
    if (andNext) await _applyToNext(row, shares);
  });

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
    final done = <WaivedEntry>[];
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
      await _people.replaceShares(e.entry.id, after);
      final row = rows[e.entry.id]!;
      await _setOneOff({row.id}, true);
      done.add(
        WaivedEntry(
          transactionId: row.id,
          before: e.shares,
          after: after,
          amountCents: row.amountCents,
          oneOffBefore: row.sharesOneOff,
        ),
      );
    }
    return WaiveResult(personId: personId, waivedCents: waived, entries: done);
  });

  /// R19.8: só devolve o que ficou como o perdão deixou.
  Future<void> undoWaive(WaiveResult result) =>
      _transactions.atomically(() async {
        for (final e in result.entries) {
          final row = await _transactions.byId(e.transactionId);
          if (row == null || !_accepts(row)) continue;
          if (row.amountCents != e.amountCents) continue;
          final now = await _people.sharesByTransaction({row.id});
          if (!sameShares(now[row.id] ?? const [], e.after)) continue;
          await _people.replaceShares(row.id, e.before);
          await _setOneOff({row.id}, e.oneOffBefore);
        }
      });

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
    final candidates = [
      for (final e in await _people.shareEntries())
        if (e.entry.accountId == refund.accountId &&
            e.entry.merchant == merchant &&
            e.entry.amountCents.isNegative &&
            !e.entry.purchaseDate.isAfter(refund.purchaseDate) &&
            sideOf(e.entry) != LedgerSide.excluded)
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
    if (row.reconciliationStatus == ReconciliationStatus.reconciled) {
      throw const ShareRefusedException(ShareRefusal.reconciled);
    }
    return row;
  }

  Future<void> _applyToNext(
    TransactionRow row,
    List<PersonShare> shares,
  ) async {
    final absorbed = row.origin == TransactionOrigin.manual
        ? const <TransactionRow>[]
        : await _transactions.manualsAbsorbedBy({row.id});
    for (final r in [row, ...absorbed]) {
      await _applyToLater(r, row.amountCents, shares);
    }
  }

  Future<void> _applyToLater(
    TransactionRow from,
    int fromCents,
    List<PersonShare> shares,
  ) async {
    final groupId = from.installmentGroupId;
    final number = from.installmentNumber;
    if (groupId == null || number == null) return;
    for (final next in await _transactions.byInstallmentGroup(groupId)) {
      if ((next.installmentNumber ?? 0) <= number || !_accepts(next)) continue;
      await _people.replaceShares(
        next.id,
        shareForAmount(shares, fromCents: fromCents, toCents: next.amountCents),
      );
      await _setOneOff({next.id}, false);
    }
  }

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
