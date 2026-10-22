import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:uuid/uuid.dart';

import '../../database/app_database.dart';

class AccountsRepository {
  AccountsRepository(this._db, {Uuid uuid = const Uuid()}) : _uuid = uuid;

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<AccountRow>> watchActive() =>
      (_db.select(_db.accounts)
            ..where((a) => a.archived.equals(false))
            ..orderBy([(a) => OrderingTerm(expression: a.createdAt)]))
          .watch();

  /// Inclui as arquivadas: o que já foi lançado nelas continua com o nome.
  Stream<List<AccountRow>> watchAll() => (_db.select(
    _db.accounts,
  )..orderBy([(a) => OrderingTerm(expression: a.createdAt)])).watch();

  Future<List<AccountRow>> active() =>
      (_db.select(_db.accounts)
            ..where((a) => a.archived.equals(false))
            ..orderBy([(a) => OrderingTerm(expression: a.createdAt)]))
          .get();

  Future<AccountRow?> byId(String id) => (_db.select(
    _db.accounts,
  )..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<AccountRow> wallet() => (_db.select(
    _db.accounts,
  )..where((a) => a.kind.equalsValue(AccountKind.wallet))).getSingle();

  Future<String> create({
    required String name,
    required Institution institution,
    required AccountKind kind,
    int? closingDay,
    int? dueDay,
    String? fileAccountId,
    DateTime? now,
  }) async {
    final id = _uuid.v4();
    await _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: id,
            name: name,
            institution: institution,
            kind: kind,
            closingDay: Value(closingDay),
            dueDay: Value(dueDay),
            fileAccountId: Value(fileAccountId),
            createdAt: (now ?? DateTime.now()).toUtc(),
          ),
        );
    return id;
  }

  /// R4.2: lembra a conta do arquivo (ACCTID do OFX) para o próximo
  /// recebimento ser identificado sozinho.
  Future<void> setFileAccountId(String id, String fileAccountId) =>
      (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(fileAccountId: Value(fileAccountId)),
      );

  Future<void> update(String id, AccountsCompanion changes) =>
      (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(changes);

  Future<void> archive(String id) =>
      (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        const AccountsCompanion(archived: Value(true)),
      );
}
