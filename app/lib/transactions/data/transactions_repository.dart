import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';
import '../../database/converters.dart';
import '../../database/seed.dart';

class TransactionsRepository {
  TransactionsRepository(this._db);

  final AppDatabase _db;

  Future<T> atomically<T>(Future<T> Function() work) => _db.transaction(work);

  Future<void> insertAll(List<TransactionsCompanion> rows) =>
      _db.batch((b) => b.insertAll(_db.transactions, rows));

  Future<TransactionRow?> byId(String id) => (_db.select(
    _db.transactions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<TransactionRow>> byIds(Set<String> ids) =>
      (_db.select(_db.transactions)..where((t) => t.id.isIn(ids))).get();

  Future<void> insertRows(List<TransactionRow> rows) =>
      _db.batch((b) => b.insertAll(_db.transactions, rows));

  Future<List<InstallmentGroupRow>> installmentGroupsByIds(Set<String> ids) =>
      (_db.select(_db.installmentGroups)..where((g) => g.id.isIn(ids))).get();

  Future<void> insertMissingInstallmentGroups(
    List<InstallmentGroupRow> groups,
  ) => _db.batch(
    (b) => b.insertAll(
      _db.installmentGroups,
      groups,
      mode: InsertMode.insertOrIgnore,
    ),
  );

  Future<bool> pairIfUnpaired(
    String id, {
    required String accountId,
    required ReconciliationStatus? status,
    required String? reconciledWithId,
    required PairKind? pairKind,
  }) async {
    final changed =
        await (_db.update(_db.transactions)..where(
              (t) =>
                  t.id.equals(id) &
                  t.accountId.equals(accountId) &
                  t.reconciledWithId.isNull(),
            ))
            .write(
              TransactionsCompanion(
                reconciliationStatus: Value(status),
                reconciledWithId: Value(reconciledWithId),
                pairKind: Value(pairKind),
              ),
            );
    return changed > 0;
  }

  /// Tudo que tem competência em [month], já como o domínio enxerga.
  /// Staging e conciliados vêm junto: quem decide o que conta é
  /// `summarizeMonth` (§5.2), nunca a consulta.
  Future<List<LedgerEntry>> ledgerFor(YearMonth month) async =>
      (await _monthQuery(month).get()).map(toLedgerEntry).toList();

  Stream<List<LedgerEntry>> watchLedgerFor(YearMonth month) => _monthQuery(
    month,
  ).watch().map((rows) => rows.map(toLedgerEntry).toList());

  Stream<List<LedgerEntry>> watchInvestments() =>
      (_db.select(_db.transactions)
            ..where(
              (t) =>
                  t.categoryId.isIn(const [
                    investmentCategoryId,
                    investmentWithdrawalCategoryId,
                  ]) &
                  t.recordStatus.equalsValue(RecordStatus.confirmed),
            )
            ..orderBy([
              (t) => OrderingTerm.desc(t.purchaseDate),
              (t) => OrderingTerm.desc(t.createdAt),
              (t) => OrderingTerm(expression: t.id),
            ]))
          .watch()
          .map((rows) => rows.map(toLedgerEntry).toList());

  /// T03: lançamentos confirmados com competência em [month], do mais
  /// recente para o mais antigo. Staging nunca aparece fora do recebimento (R4.3).
  Stream<List<TransactionRow>> watchConfirmedIn(YearMonth month) =>
      (_db.select(_db.transactions)
            ..where(
              (t) =>
                  t.competence.equals(const YearMonthConverter().toSql(month)) &
                  t.recordStatus.equalsValue(RecordStatus.confirmed),
            )
            ..orderBy([
              (t) => OrderingTerm.desc(t.purchaseDate),
              (t) => OrderingTerm.desc(t.createdAt),
            ]))
          .watch();

  Stream<TransactionRow?> watchById(String id) => (_db.select(
    _db.transactions,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  /// Importados que absorveram um manual (R11.6): os demais são "Não
  /// lançado" na T03.
  Stream<Set<String>> watchPairedImportedIds() {
    final t = _db.transactions;
    return (_db.selectOnly(t)
          ..addColumns([t.reconciledWithId])
          ..where(
            t.origin.equalsValue(TransactionOrigin.manual) &
                t.reconciledWithId.isNotNull(),
          ))
        .map((r) => r.read(t.reconciledWithId)!)
        .watch()
        .map((ids) => ids.toSet());
  }

  Future<void> updateMany(Set<String> ids, TransactionsCompanion changes) =>
      (_db.update(
        _db.transactions,
      )..where((t) => t.id.isIn(ids))).write(changes);

  /// Descrições limpas distintas: o D01 (R7.2) compara com
  /// `normalizeDescription` em Dart antes de buscar as linhas.
  Future<List<String>> distinctDescriptions() {
    final t = _db.transactions;
    return (_db.selectOnly(t, distinct: true)..addColumns([t.cleanDescription]))
        .map((r) => r.read(t.cleanDescription)!)
        .get();
  }

  /// Descrições limpas já confirmadas: o resultado marca o resto como
  /// "Estabelecimento novo".
  Future<List<String>> confirmedDescriptions() {
    final t = _db.transactions;
    return (_db.selectOnly(t, distinct: true)
          ..addColumns([t.cleanDescription])
          ..where(t.recordStatus.equalsValue(RecordStatus.confirmed)))
        .map((r) => r.read(t.cleanDescription)!)
        .get();
  }

  Future<List<TransactionRow>> byDescriptions(Set<String> descriptions) =>
      (_db.select(
        _db.transactions,
      )..where((t) => t.cleanDescription.isIn(descriptions))).get();

  /// As parcelas de um mesmo parcelamento, em ordem.
  Future<List<TransactionRow>> byInstallmentGroup(String groupId) =>
      (_db.select(_db.transactions)
            ..where((t) => t.installmentGroupId.equals(groupId))
            ..orderBy([(t) => OrderingTerm(expression: t.installmentNumber)]))
          .get();

  /// R11.1: manuais abertos (`awaiting`/`notFound`) e confirmados da conta.
  /// O manual adicionado dentro do recebimento (R4.10) está em staging e nunca
  /// concilia com o próprio lote.
  Future<List<ManualEntry>> openManuals(String accountId) async =>
      (await _openManualsQuery(accountId).get()).map(toManualEntry).toList();

  /// Resultado do recebimento: o lote [batchId] e os manuais abertos da conta dele.
  Future<List<TransactionRow>> batchWithOpenManuals(
    String batchId,
    String accountId,
  ) => _batchWithOpenManualsQuery(batchId, accountId).get();

  /// O mesmo, relido a cada mudança (excluir ou mudar a conta de um "Não
  /// encontrado", separar um par).
  Stream<List<TransactionRow>> watchBatchWithOpenManuals(
    String batchId,
    String accountId,
  ) => _batchWithOpenManualsQuery(batchId, accountId).watch();

  SimpleSelectStatement<$TransactionsTable, TransactionRow>
  _batchWithOpenManualsQuery(String batchId, String accountId) => _db.select(
    _db.transactions,
  )..where((t) => t.batchId.equals(batchId) | _isOpenManualOf(t, accountId));

  SimpleSelectStatement<$TransactionsTable, TransactionRow> _openManualsQuery(
    String accountId,
  ) =>
      _db.select(_db.transactions)..where((t) => _isOpenManualOf(t, accountId));

  Expression<bool> _isOpenManualOf($TransactionsTable t, String accountId) =>
      t.accountId.equals(accountId) &
      t.origin.equalsValue(TransactionOrigin.manual) &
      t.recordStatus.equalsValue(RecordStatus.confirmed) &
      t.reconciliationStatus.isInValues([
        ReconciliationStatus.awaiting,
        ReconciliationStatus.notFound,
      ]);

  Future<List<TransactionRow>> byBatch(String batchId) => (_db.select(
    _db.transactions,
  )..where((t) => t.batchId.equals(batchId))).get();

  Stream<List<TransactionRow>> watchByBatch(String batchId) => (_db.select(
    _db.transactions,
  )..where((t) => t.batchId.equals(batchId))).watch();

  /// R5.3/R5.4: os importados já confirmados da conta, base da deduplicação.
  Future<List<TransactionRow>> confirmedImported(String accountId) =>
      (_db.select(_db.transactions)..where(
            (t) =>
                t.accountId.equals(accountId) &
                t.origin.equalsValue(TransactionOrigin.imported) &
                t.recordStatus.equalsValue(RecordStatus.confirmed),
          ))
          .get();

  Future<List<TransactionRow>> confirmedOrManualBetween(
    DateTime from,
    DateTime to,
  ) =>
      (_db.select(_db.transactions)..where(
            (t) =>
                (t.recordStatus.equalsValue(RecordStatus.confirmed) |
                    t.origin.equalsValue(TransactionOrigin.manual)) &
                t.purchaseDate.isBiggerOrEqualValue(from) &
                t.purchaseDate.isSmallerOrEqualValue(to),
          ))
          .get();

  /// T08: o que entrou numa fatura (importados confirmados).
  Future<List<TransactionRow>> confirmedInStatement(String statementId) =>
      (_db.select(_db.transactions)..where(
            (t) =>
                t.statementId.equals(statementId) &
                t.origin.equalsValue(TransactionOrigin.imported) &
                t.recordStatus.equalsValue(RecordStatus.confirmed),
          ))
          .get();

  /// Linhas com competência em [month], para simular a confirmação (R10.8).
  Future<List<TransactionRow>> rowsIn(YearMonth month) =>
      _monthQuery(month).get();

  /// R8.2: grupos de parcelas importadas já confirmadas da conta e as parcelas
  /// que cada um já tem.
  Future<List<ExistingInstallmentGroup>> importedInstallmentGroups(
    String accountId,
  ) async {
    final t = _db.transactions;
    final g = _db.installmentGroups;
    final rows =
        await (_db.select(t).join([
              innerJoin(g, g.id.equalsExp(t.installmentGroupId)),
            ])..where(
              t.accountId.equals(accountId) &
                  t.origin.equalsValue(TransactionOrigin.imported) &
                  t.recordStatus.equalsValue(RecordStatus.confirmed),
            ))
            .get();
    final taken = <String, Set<int>>{};
    final keys = <String, String>{};
    for (final r in rows) {
      final group = r.readTable(g);
      final row = r.readTable(t);
      keys[group.id] = installmentGroupKey(
        accountId: group.accountId,
        cleanDescription: group.cleanDescription,
        installment: Installment(1, group.totalInstallments),
        amountCents: group.installmentAmountCents,
      );
      (taken[group.id] ??= {}).add(row.installmentNumber!);
    }
    return [
      for (final MapEntry(:key, :value) in keys.entries)
        ExistingInstallmentGroup(key, value, taken[key]!),
    ];
  }

  Future<void> insertInstallmentGroups(
    List<InstallmentGroupsCompanion> groups,
  ) => _db.batch((b) => b.insertAll(_db.installmentGroups, groups));

  /// Manuais que importados de [importedIds] absorveram (R11.11).
  Future<List<TransactionRow>> manualsAbsorbedBy(Set<String> importedIds) =>
      (_db.select(_db.transactions)..where(
            (t) =>
                t.origin.equalsValue(TransactionOrigin.manual) &
                t.reconciledWithId.isIn(importedIds),
          ))
          .get();

  Future<void> updateReconciliation(
    String id, {
    required ReconciliationStatus? status,
    String? reconciledWithId,
    PairKind? pairKind,
  }) => (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
    TransactionsCompanion(
      reconciliationStatus: Value(status),
      reconciledWithId: Value(reconciledWithId),
      pairKind: Value(pairKind),
    ),
  );

  Future<void> update(String id, TransactionsCompanion changes) => (_db.update(
    _db.transactions,
  )..where((t) => t.id.equals(id))).write(changes);

  Future<int> deleteByIds(Set<String> ids) =>
      (_db.delete(_db.transactions)..where((t) => t.id.isIn(ids))).go();

  /// Grava um lançamento manual inteiro (o grupo, se parcelado, e as linhas)
  /// numa transação: ou entra tudo, ou nada.
  Future<void> insertManual(
    List<TransactionsCompanion> rows, {
    InstallmentGroupsCompanion? group,
  }) => _db.transaction(() async {
    if (group != null) await _db.into(_db.installmentGroups).insert(group);
    await _db.batch((b) => b.insertAll(_db.transactions, rows));
  });

  /// Apaga [ids] e os grupos de parcela que ficaram sem nenhuma linha.
  Future<void> deleteWithEmptyGroups(Set<String> ids) =>
      _db.transaction(() async {
        final groupIds =
            await (_db.selectOnly(_db.transactions, distinct: true)
                  ..addColumns([_db.transactions.installmentGroupId])
                  ..where(
                    _db.transactions.id.isIn(ids) &
                        _db.transactions.installmentGroupId.isNotNull(),
                  ))
                .map((r) => r.read(_db.transactions.installmentGroupId)!)
                .get();
        await deleteByIds(ids);
        for (final groupId in groupIds) {
          final left =
              await (_db.select(_db.transactions)
                    ..where((t) => t.installmentGroupId.equals(groupId))
                    ..limit(1))
                  .get();
          if (left.isEmpty) {
            await (_db.delete(
              _db.installmentGroups,
            )..where((g) => g.id.equals(groupId))).go();
          }
        }
      });

  /// R9.9: descrições já usadas que começam com [prefix], da mais recente
  /// para a mais antiga. Só confirmados: staging nunca aparece fora do recebimento.
  Future<List<String>> descriptionSuggestions(String prefix, {int limit = 5}) {
    final t = _db.transactions;
    final latest = t.createdAt.max();
    return (_db.selectOnly(t)
          ..addColumns([t.cleanDescription, latest])
          ..where(
            t.recordStatus.equalsValue(RecordStatus.confirmed) &
                t.cleanDescription.like(
                  '${_escapeLike(prefix.trim())}%',
                  escapeChar: '!',
                ),
          )
          ..groupBy([t.cleanDescription])
          ..orderBy([OrderingTerm.desc(latest)])
          ..limit(limit))
        .map((r) => r.read(t.cleanDescription)!)
        .get();
  }

  SimpleSelectStatement<$TransactionsTable, TransactionRow> _monthQuery(
    YearMonth month,
  ) => _db.select(
    _db.transactions,
  )..where((t) => t.competence.equals(const YearMonthConverter().toSql(month)));
}

/// Texto digitado vira literal no LIKE (escape `!`).
String _escapeLike(String s) =>
    s.replaceAll('!', '!!').replaceAll('%', '!%').replaceAll('_', '!_');

LedgerEntry toLedgerEntry(TransactionRow r) => LedgerEntry(
  id: r.id,
  accountId: r.accountId,
  competence: r.competence,
  purchaseDate: r.purchaseDate,
  amountCents: r.amountCents,
  type: r.type,
  origin: r.origin,
  recordStatus: r.recordStatus,
  reconciliationStatus: r.reconciliationStatus,
  categoryId: r.categoryId,
  merchant: r.cleanDescription,
  ownTransfer: r.ownTransfer,
  othersCents: r.othersCents,
  isInvestment: isInvestmentCategory(r.categoryId),
);

bool isInvestmentCategory(String? categoryId) =>
    categoryId == investmentCategoryId ||
    categoryId == investmentWithdrawalCategoryId;

ManualEntry toManualEntry(TransactionRow r) => ManualEntry(
  id: r.id,
  accountId: r.accountId,
  date: r.purchaseDate,
  amountCents: r.amountCents,
  status: r.reconciliationStatus ?? ReconciliationStatus.none,
  createdAt: r.createdAt,
  cleanDescription: r.cleanDescription,
  categoryId: r.categoryId,
  note: r.note,
  installment: _installmentOf(r),
  installmentGroupId: r.installmentGroupId,
);

ImportedEntry toImportedEntry(TransactionRow r) => ImportedEntry(
  id: r.id,
  accountId: r.accountId,
  date: r.purchaseDate,
  amountCents: r.amountCents,
  originalDescription: r.originalDescription ?? r.cleanDescription,
  type: r.type,
  categoryId: r.categoryId,
  installment: _installmentOf(r),
  ownTransfer: r.ownTransfer,
);

Installment? _installmentOf(TransactionRow r) =>
    r.installmentNumber == null || r.installmentTotal == null
    ? null
    : Installment(r.installmentNumber!, r.installmentTotal!);
