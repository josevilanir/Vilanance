import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:uuid/uuid.dart';

import '../../database/app_database.dart';
import '../../transactions/data/transactions_repository.dart';

/// R19: pessoas e as partes delas nos lançamentos. Só guarda; a regra de
/// quanto cada um deve mora em `finance_core`.
class PeopleRepository {
  PeopleRepository(this._db, {Uuid uuid = const Uuid()}) : _uuid = uuid;

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<PersonRow>> watchActive() =>
      (_db.select(_db.people)
            ..where((p) => p.archived.equals(false))
            ..orderBy([(p) => OrderingTerm(expression: p.createdAt)]))
          .watch();

  /// Inclui as arquivadas: o que já foi dividido com elas continua com o nome.
  Stream<List<PersonRow>> watchAll() => (_db.select(
    _db.people,
  )..orderBy([(p) => OrderingTerm(expression: p.createdAt)])).watch();

  Future<String> create({required String name, DateTime? now}) async {
    final id = _uuid.v4();
    await _db
        .into(_db.people)
        .insert(
          PeopleCompanion.insert(
            id: id,
            name: name,
            createdAt: (now ?? DateTime.now()).toUtc(),
          ),
        );
    return id;
  }

  Future<void> rename(String id, String name) => (_db.update(
    _db.people,
  )..where((p) => p.id.equals(id))).write(PeopleCompanion(name: Value(name)));

  /// R19.11: pessoa nunca é apagada, só arquivada.
  Future<void> archive(String id) =>
      (_db.update(_db.people)..where((p) => p.id.equals(id))).write(
        const PeopleCompanion(archived: Value(true)),
      );

  Future<void> unarchive(String id) =>
      (_db.update(_db.people)..where((p) => p.id.equals(id))).write(
        const PeopleCompanion(archived: Value(false)),
      );

  Future<List<PersonRow>> all() => (_db.select(
    _db.people,
  )..orderBy([(p) => OrderingTerm(expression: p.createdAt)])).get();

  Future<PersonRow?> byId(String id) =>
      (_db.select(_db.people)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<List<TransactionShareRow>> sharesOf(Set<String> transactionIds) =>
      (_db.select(
        _db.transactionShares,
      )..where((s) => s.transactionId.isIn(transactionIds))).get();

  /// R19.1: troca as partes do lançamento e acerta `othersCents` na mesma
  /// transação; é o único caminho que grava as duas coisas.
  Future<void> replaceShares(String transactionId, List<PersonShare> shares) =>
      _db.transaction(() async {
        final row = await (_db.select(
          _db.transactions,
        )..where((t) => t.id.equals(transactionId))).getSingleOrNull();
        if (row == null) {
          throw StateError('Lançamento $transactionId não existe');
        }
        if (!isValidSplit(row.amountCents, shares)) {
          throw ArgumentError.value(
            shares,
            'shares',
            'divisão inválida (R19.1)',
          );
        }
        await (_db.delete(
          _db.transactionShares,
        )..where((s) => s.transactionId.equals(transactionId))).go();
        await _insertShares(transactionId, shares);
      });

  Future<Map<String, List<PersonShare>>> sharesByTransaction(
    Set<String> transactionIds,
  ) async {
    final byTransaction = <String, List<PersonShare>>{};
    for (final r in await sharesOf(transactionIds)) {
      byTransaction
          .putIfAbsent(r.transactionId, () => [])
          .add(PersonShare(r.personId, r.amountCents));
    }
    return byTransaction;
  }

  Stream<List<PersonShare>> watchSharesOf(String transactionId) =>
      (_db.select(_db.transactionShares)
            ..where((s) => s.transactionId.equals(transactionId))
            ..orderBy([(s) => OrderingTerm(expression: s.personId)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows) PersonShare(r.personId, r.amountCents),
            ],
          );

  Stream<List<({TransactionRow row, int shareCents})>> watchRowsSharedWith(
    String personId,
  ) {
    final s = _db.transactionShares;
    final t = _db.transactions;
    final query = _db.select(s).join([
      innerJoin(t, t.id.equalsExp(s.transactionId)),
    ])..where(s.personId.equals(personId));
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          (row: r.readTable(t), shareCents: r.readTable(s).amountCents),
      ],
    );
  }

  Stream<Map<String, List<PersonShare>>> watchSharesOfBatch(String batchId) {
    final s = _db.transactionShares;
    final t = _db.transactions;
    final query =
        _db.select(s).join([innerJoin(t, t.id.equalsExp(s.transactionId))])
          ..where(t.batchId.equals(batchId))
          ..orderBy([OrderingTerm(expression: s.personId)]);
    return query.watch().map((rows) {
      final byTransaction = <String, List<PersonShare>>{};
      for (final r in rows) {
        final share = r.readTable(s);
        byTransaction
            .putIfAbsent(share.transactionId, () => [])
            .add(PersonShare(share.personId, share.amountCents));
      }
      return byTransaction;
    });
  }

  /// R19.3: tira as partes e zera `othersCents` juntos.
  Future<void> removeShares(Set<String> transactionIds) =>
      _db.transaction(() async {
        await (_db.delete(
          _db.transactionShares,
        )..where((s) => s.transactionId.isIn(transactionIds))).go();
        await (_db.update(_db.transactions)
              ..where((t) => t.id.isIn(transactionIds)))
            .write(const TransactionsCompanion(othersCents: Value(0)));
      });

  /// Desfazer a exclusão: devolve as partes lidas antes de apagar, depois que
  /// o lançamento voltou. `othersCents` é refeito pela soma.
  Future<void> restoreShares(List<TransactionShareRow> rows) =>
      _db.transaction(() async {
        final byTransaction = <String, List<PersonShare>>{};
        for (final r in rows) {
          byTransaction
              .putIfAbsent(r.transactionId, () => [])
              .add(PersonShare(r.personId, r.amountCents));
        }
        for (final e in byTransaction.entries) {
          await _insertShares(e.key, e.value);
        }
      });

  /// R19.3: todo lançamento que tem partes, com as partes. Staging e
  /// conciliado vêm junto: quem decide o que conta é `sideOf`.
  Future<List<ShareEntry>> shareEntries() async =>
      _toShareEntries(await _shareEntriesQuery().get());

  Stream<List<ShareEntry>> watchShareEntries() =>
      _shareEntriesQuery().watch().map(_toShareEntries);

  JoinedSelectStatement<HasResultSet, dynamic> _shareEntriesQuery() {
    final s = _db.transactionShares;
    return _db.select(s).join([
      innerJoin(
        _db.transactions,
        _db.transactions.id.equalsExp(s.transactionId),
      ),
      innerJoin(_db.people, _db.people.id.equalsExp(s.personId)),
    ])..orderBy([
      OrderingTerm(expression: _db.people.createdAt),
      OrderingTerm(expression: s.personId),
    ]);
  }

  List<ShareEntry> _toShareEntries(List<TypedResult> rows) {
    final entries = <String, LedgerEntry>{};
    final shares = <String, List<PersonShare>>{};
    for (final r in rows) {
      final share = r.readTable(_db.transactionShares);
      final tx = r.readTable(_db.transactions);
      entries[tx.id] = toLedgerEntry(tx);
      shares
          .putIfAbsent(tx.id, () => [])
          .add(PersonShare(share.personId, share.amountCents));
    }
    return [
      for (final e in entries.entries) ShareEntry(e.value, shares[e.key]!),
    ];
  }

  Future<void> _insertShares(
    String transactionId,
    List<PersonShare> shares,
  ) async {
    await _db.batch(
      (b) => b.insertAll(_db.transactionShares, [
        for (final s in shares)
          TransactionSharesCompanion.insert(
            transactionId: transactionId,
            personId: s.personId,
            amountCents: s.amountCents,
          ),
      ]),
    );
    final total = await _sumOf(transactionId);
    await (_db.update(_db.transactions)
          ..where((t) => t.id.equals(transactionId)))
        .write(TransactionsCompanion(othersCents: Value(total)));
  }

  Future<int> _sumOf(String transactionId) async {
    final sum = _db.transactionShares.amountCents.sum();
    final row =
        await (_db.selectOnly(_db.transactionShares)
              ..addColumns([sum])
              ..where(
                _db.transactionShares.transactionId.equals(transactionId),
              ))
            .getSingle();
    return row.read(sum) ?? 0;
  }
}
