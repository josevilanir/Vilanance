import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../import_batches/data/import_batches_repository.dart';
import '../data/accounts_repository.dart';

/// Pedido que a regra não aceita. A tela já evita; isto é a garantia.
class AccountRejected implements Exception {
  const AccountRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

/// T08: criar, editar e arquivar contas. A Carteira é do sistema (§4): não
/// é criada, editada nem arquivada por aqui.
class AccountsService {
  AccountsService({
    required AccountsRepository accounts,
    required ImportBatchesRepository batches,
    required DateTime Function() clock,
  }) : _accounts = accounts,
       _batches = batches,
       _clock = clock;

  final AccountsRepository _accounts;
  final ImportBatchesRepository _batches;
  final DateTime Function() _clock;

  Future<String> create({
    required String name,
    required Institution institution,
    required AccountKind kind,
    int? closingDay,
    int? dueDay,
  }) async {
    if (kind == AccountKind.wallet || institution == Institution.none) {
      throw const AccountRejected('A Carteira já existe');
    }
    _check(name, kind, closingDay, dueDay);
    return _accounts.create(
      name: name.trim(),
      institution: institution,
      kind: kind,
      closingDay: closingDay,
      dueDay: dueDay,
      now: _clock(),
    );
  }

  /// Tipo e instituição não mudam: os recebimentos e a conciliação já
  /// gravados dependem deles (R4.2, R11.12).
  Future<void> update(
    String id, {
    required String name,
    int? closingDay,
    int? dueDay,
  }) async {
    final account = await _editable(id);
    _check(name, account.kind, closingDay, dueDay);
    await _accounts.update(
      id,
      AccountsCompanion(
        name: Value(name.trim()),
        closingDay: Value(closingDay),
        dueDay: Value(dueDay),
      ),
    );
  }

  /// Arquivada sai das listas e do "+ Lançar"; os lançamentos ficam.
  Future<void> archive(String id) async {
    await _editable(id);
    if ((await _batches.staging())?.accountId == id) {
      throw const AccountRejected(
        'Termine ou descarte o recebimento pendente desta conta antes',
      );
    }
    await _accounts.archive(id);
  }

  Future<AccountRow> _editable(String id) async {
    final account = await _accounts.byId(id);
    if (account == null) throw AccountRejected('Conta $id não existe');
    if (account.isSystem) {
      throw AccountRejected('${account.name} é do sistema');
    }
    return account;
  }

  void _check(String name, AccountKind kind, int? closingDay, int? dueDay) {
    if (name.trim().isEmpty) throw const AccountRejected('Informe o nome');
    if (!hasValidBillingDays(kind, closingDay, dueDay)) {
      throw const AccountRejected(
        'Cartão precisa dos dias de fechamento e vencimento (1 a 31)',
      );
    }
  }
}

final accountsServiceProvider = Provider(
  (ref) => AccountsService(
    accounts: ref.watch(accountsRepositoryProvider),
    batches: ref.watch(importBatchesRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);
