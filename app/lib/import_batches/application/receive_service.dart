import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:uuid/uuid.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../categories/data/categories_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../merchant_rules/data/merchant_rules_repository.dart';
import '../../transactions/application/transactions_service.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/import_batches_repository.dart';
import '../data/statement_file.dart';

sealed class ReceiveOutcome {
  const ReceiveOutcome();
}

/// Lote criado em staging, pronto para o resultado.
final class ReceiveStarted extends ReceiveOutcome {
  const ReceiveStarted(this.batchId);

  final String batchId;
}

/// Formato não reconhecido ou arquivo sem nenhum lançamento.
final class ReceiveUnsupported extends ReceiveOutcome {
  const ReceiveUnsupported(this.reason);

  final String reason;
}

/// R5.1: "Este arquivo já foi recebido em DD/MM".
final class ReceiveAlreadyReceived extends ReceiveOutcome {
  const ReceiveAlreadyReceived(this.receivedAt);

  final DateTime receivedAt;
}

/// R4.7: já existe um lote em staging; é preciso terminar ou descartar.
final class ReceivePending extends ReceiveOutcome {
  const ReceivePending(this.batchId);

  final String batchId;
}

/// R4.2: o arquivo não identificou a conta; o usuário escolhe entre
/// [candidates] (contas do mesmo tipo) ou cria uma.
final class ReceiveNeedsAccount extends ReceiveOutcome {
  const ReceiveNeedsAccount(this.file, this.statement, this.candidates);

  final StatementFile file;
  final ParsedStatement statement;
  final List<AccountRow> candidates;
}

/// T05: do arquivo ao lote em staging (R4.1).
///
/// Nada em staging aparece nos números (R4.3), e nenhum manual é tocado antes
/// da confirmação: a conciliação grava o par só no importado.
class ReceiveService {
  ReceiveService({
    required ImportBatchesRepository batches,
    required TransactionsRepository transactions,
    required AccountsRepository accounts,
    required CategoriesRepository categories,
    required MerchantRulesRepository merchantRules,
    required InTransaction inTransaction,
    required DateTime Function() clock,
    Uuid uuid = const Uuid(),
  }) : _batches = batches,
       _transactions = transactions,
       _accounts = accounts,
       _categories = categories,
       _merchantRules = merchantRules,
       _inTransaction = inTransaction,
       _clock = clock,
       _uuid = uuid;

  final ImportBatchesRepository _batches;
  final TransactionsRepository _transactions;
  final AccountsRepository _accounts;
  final CategoriesRepository _categories;
  final MerchantRulesRepository _merchantRules;
  final InTransaction _inTransaction;
  final DateTime Function() _clock;
  final Uuid _uuid;

  /// Valida o arquivo (R4.7, formato, R5.1) e, se a conta for
  /// identificada (R4.2), cria o lote. [suggestedAccountId] é a conta de onde a
  /// pessoa tocou em "Receber": só decide se o arquivo não disser outra coisa.
  Future<ReceiveOutcome> start(
    StatementFile file, {
    String? suggestedAccountId,
  }) async {
    final pending = await _batches.staging();
    if (pending != null) return ReceivePending(pending.id);

    final ParsedStatement statement;
    try {
      statement = parseStatement(file.bytes);
    } on UnsupportedStatementException catch (e) {
      return ReceiveUnsupported(e.message);
    }
    if (statement.periodStart == null || statement.periodEnd == null) {
      return const ReceiveUnsupported('nenhum lançamento no arquivo');
    }
    final previous = await _batches.confirmedWithHash(statement.fileHash);
    if (previous != null) {
      return ReceiveAlreadyReceived(previous.confirmedAt ?? previous.createdAt);
    }

    final candidates = [
      for (final a in await _accounts.active())
        if (a.kind == statement.accountKind) a,
    ];
    final account = _identify(statement, candidates, suggestedAccountId);
    if (account == null) {
      return ReceiveNeedsAccount(file, statement, candidates);
    }
    return startWithAccount(file, statement, account.id);
  }

  /// R4.2: a conta que o usuário escolheu. A conta do arquivo (ACCTID do OFX)
  /// fica lembrada para o próximo recebimento ser identificado sozinho.
  Future<ReceiveOutcome> startWithAccount(
    StatementFile file,
    ParsedStatement statement,
    String accountId,
  ) async {
    final account = await _accounts.byId(accountId);
    if (account == null) throw StateError('Conta $accountId não existe');
    if (statement.accountIdHint case final hint?) {
      await _accounts.setFileAccountId(account.id, hint);
    }
    return ReceiveStarted(await _createBatch(file, statement, account));
  }

  /// Nenhuma conta compatível ainda (contas só ganham tela na T08): cria a
  /// conta do arquivo e segue com ela.
  Future<ReceiveOutcome> startWithNewAccount(
    StatementFile file,
    ParsedStatement statement, {
    required String name,
    int? closingDay,
  }) async {
    final id = await _accounts.create(
      name: name.trim(),
      institution: statement.institution,
      kind: statement.accountKind,
      closingDay: closingDay,
      now: _clock(),
    );
    return startWithAccount(file, statement, id);
  }

  /// "Trocar": o lote passa para outra conta. A deduplicação é refeita contra
  /// a conta nova (R5.5) e os pares, apagados: a conciliação volta a rodar
  /// sozinha na tela de resultado.
  Future<void> changeAccount(String batchId, String accountId) =>
      _inTransaction(() async {
        final batch = await _requireStaging(batchId);
        final rows = [
          for (final r in await _transactions.byBatch(batch.id))
            if (r.origin == TransactionOrigin.imported) r,
        ];
        final candidates = {
          for (final r in rows) r.id: _rowCandidate(r, accountId),
        };
        final flags = await _duplicateFlags(
          accountId,
          candidates.values.toList(),
        );
        for (final r in rows) {
          final flag = flags[r.id]!;
          await _transactions.update(
            r.id,
            TransactionsCompanion(
              accountId: Value(accountId),
              dedupHash: Value(dedupFingerprint(candidates[r.id]!)),
              duplicateFlag: Value(flag),
              includedInBatch: Value(flag != DedupFlag.alreadyExists),
              reconciledWithId: const Value(null),
              pairKind: const Value(null),
              pairDeclined: const Value(false),
            ),
          );
        }
        await _batches.update(
          batch.id,
          ImportBatchesCompanion(
            accountId: Value(accountId),
            reconciledAt: const Value(null),
          ),
        );
      });

  /// R4.4: descartar apaga tudo o que o lote trouxe. Nenhum manual
  /// confirmado é afetado: o par só existia no importado.
  Future<void> discard(String batchId) => _inTransaction(() async {
    final batch = await _requireStaging(batchId);
    final ids = {for (final r in await _transactions.byBatch(batch.id)) r.id};
    await _transactions.deleteWithEmptyGroups(ids);
    await _batches.update(
      batch.id,
      const ImportBatchesCompanion(status: Value(BatchStatus.discarded)),
    );
  });

  /// R4.2: pela conta do arquivo (OFX), pela única conta do banco que o arquivo
  /// identificou ou pela sugerida; as duas últimas, só se o arquivo não as
  /// contradisser. Na dúvida, nulo: quem decide é o usuário.
  AccountRow? _identify(
    ParsedStatement s,
    List<AccountRow> candidates,
    String? suggestedId,
  ) {
    final hint = s.accountIdHint;
    if (hint != null) {
      for (final a in candidates) {
        if (a.fileAccountId == hint) return a;
      }
    }
    final sameBank = [
      for (final a in candidates)
        if (s.institution != Institution.other &&
            a.institution == s.institution)
          a,
    ];
    if (sameBank.length == 1 && !_contradicts(s, sameBank.single)) {
      return sameBank.single;
    }
    for (final a in candidates) {
      if (a.id == suggestedId && !_contradicts(s, a)) return a;
    }
    return null;
  }

  /// O arquivo diz outro banco, ou outro ACCTID do que a conta já lembra.
  bool _contradicts(ParsedStatement s, AccountRow account) {
    final hint = s.accountIdHint;
    final known = account.fileAccountId;
    return (s.institution != Institution.other &&
            s.institution != account.institution) ||
        (hint != null && known != null && hint != known);
  }

  Future<String> _createBatch(
    StatementFile file,
    ParsedStatement statement,
    AccountRow account,
  ) async {
    final batchId = _uuid.v4();
    await _inTransaction(() async {
      if (await _batches.staging() != null) {
        throw StateError('Já existe um lote em staging (R4.7)');
      }
      final now = _clock();
      await _batches.insert(
        ImportBatchesCompanion.insert(
          id: batchId,
          accountId: Value(account.id),
          fileName: file.name,
          fileHash: statement.fileHash,
          format: statement.format.name,
          status: BatchStatus.staging,
          periodStart: Value(statement.periodStart),
          periodEnd: Value(statement.periodEnd),
          readCount: Value(statement.readCount),
          ignoredCount: Value(statement.ignoredCount),
          ignoredLines: Value(_ignoredJson(statement.ignored)),
          createdAt: now,
        ),
      );
      await _transactions.insertAll(
        await _stagingRows(statement, account, batchId, now),
      );
    });
    return batchId;
  }

  Future<List<TransactionsCompanion>> _stagingRows(
    ParsedStatement statement,
    AccountRow account,
    String batchId,
    DateTime now,
  ) async {
    final systemIds = await _categories.systemIds();
    final userRules = await _merchantRules.userRules();
    final userRuleIds = {for (final r in userRules) r.id};
    final rules = [
      ...userRules,
      ...toMerchantRules(systemMerchantRules, (c) => systemIds[c]!),
    ];
    // R2.1: sem cartão cadastrado, o pagamento de fatura do extrato conta
    // como gasto em "Fatura não detalhada".
    final hasCard = (await _accounts.active()).any(
      (a) => a.kind == AccountKind.creditCard,
    );
    final lines = [for (final l in statement.lines) (id: _uuid.v4(), line: l)];
    final candidates = {
      for (final (:id, :line) in lines)
        id: _lineCandidate(id, account.id, line),
    };
    final flags = await _duplicateFlags(account.id, candidates.values.toList());
    return [
      for (final (:id, :line) in lines)
        _stagingRow(
          id: id,
          line: line,
          batchId: batchId,
          accountId: account.id,
          resolution: resolveMerchant(line.description, rules),
          userRuleIds: userRuleIds,
          isChecking: statement.accountKind == AccountKind.checking,
          undetailedBill:
              !hasCard &&
              statement.accountKind == AccountKind.checking &&
              line.type == TransactionType.billPayment,
          systemIds: systemIds,
          hash: dedupFingerprint(candidates[id]!),
          flag: flags[id]!,
          now: now,
        ),
    ];
  }

  TransactionsCompanion _stagingRow({
    required String id,
    required ParsedLine line,
    required String batchId,
    required String accountId,
    required MerchantResolution resolution,
    required Set<String> userRuleIds,
    required bool isChecking,
    required bool undetailedBill,
    required Map<SystemCategory, String> systemIds,
    required String hash,
    required DedupFlag flag,
    required DateTime now,
  }) {
    final type = undetailedBill ? TransactionType.purchase : line.type;
    final byType = undetailedBill
        ? SystemCategory.undetailedBill
        : categoryForType(type);
    return TransactionsCompanion.insert(
      id: id,
      accountId: accountId,
      batchId: Value(batchId),
      origin: TransactionOrigin.imported,
      purchaseDate: line.date,
      competence: competenceOf(line.date, installment: line.installment),
      originalDescription: Value(line.description),
      cleanDescription: resolution.cleanName,
      amountCents: line.amountCents,
      type: type,
      categoryId: Value(
        _ruledCategoryId(
              line,
              resolution,
              isUserRule: userRuleIds.contains(resolution.categoryRuleId),
              isChecking: isChecking,
              systemIds: systemIds,
            ) ??
            systemIds[byType],
      ),
      installmentNumber: Value(line.installment?.number),
      installmentTotal: Value(line.installment?.total),
      recordStatus: RecordStatus.staging,
      includedInBatch: Value(flag != DedupFlag.alreadyExists),
      duplicateFlag: Value(flag),
      dedupHash: Value(hash),
      createdAt: now,
    );
  }

  String? _ruledCategoryId(
    ParsedLine line,
    MerchantResolution resolution, {
    required bool isUserRule,
    required bool isChecking,
    required Map<SystemCategory, String> systemIds,
  }) {
    final ruled = resolution.categoryId;
    if (isUserRule) {
      final isInvestmentRule =
          ruled == systemIds[SystemCategory.investment] ||
          ruled == systemIds[SystemCategory.investmentWithdrawal];
      return isInvestmentRule
          ? systemIds[investmentSide(line.type, line.amountCents)]
          : ruled;
    }
    final detected = isChecking
        ? investmentCategoryFor(line.description, line.type, line.amountCents)
        : null;
    return detected == null ? ruled : systemIds[detected];
  }

  /// R5.3/R5.4 contra os importados já confirmados da mesma conta (R5.5).
  Future<Map<String, DedupFlag>> _duplicateFlags(
    String accountId,
    List<DedupCandidate> incoming,
  ) async => classifyDuplicates(
    incoming: incoming,
    existing: [
      for (final r in await _transactions.confirmedImported(accountId))
        _rowCandidate(r, accountId),
    ],
  );

  Future<ImportBatchRow> _requireStaging(String batchId) async {
    final batch = await _batches.byId(batchId);
    if (batch == null || batch.status != BatchStatus.staging) {
      throw StateError('Lote $batchId não está em staging');
    }
    return batch;
  }
}

DedupCandidate _lineCandidate(String id, String accountId, ParsedLine l) =>
    DedupCandidate(
      id: id,
      accountId: accountId,
      date: l.date,
      amountCents: l.amountCents,
      description: l.description,
      installment: l.installment,
    );

DedupCandidate _rowCandidate(TransactionRow r, String accountId) {
  final entry = toImportedEntry(r);
  return DedupCandidate(
    id: r.id,
    accountId: accountId,
    date: entry.date,
    amountCents: entry.amountCents,
    description: entry.originalDescription,
    installment: entry.installment,
  );
}

/// R4.5: "X lidos, Y ignorados", com o motivo de cada linha.
String _ignoredJson(List<IgnoredLine> ignored) => jsonEncode([
  for (final l in ignored)
    {'line': l.lineNumber, 'raw': l.raw, 'reason': l.reason},
]);

final receiveServiceProvider = Provider((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ReceiveService(
    batches: ref.watch(importBatchesRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    accounts: ref.watch(accountsRepositoryProvider),
    categories: ref.watch(categoriesRepositoryProvider),
    merchantRules: ref.watch(merchantRulesRepositoryProvider),
    inTransaction: db.transaction,
    clock: ref.watch(clockProvider),
  );
});
