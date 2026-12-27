import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:statement_parser/statement_parser.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../categories/data/categories_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../import_batches/data/import_batches_repository.dart';
import '../../transactions/application/manual_entry_service.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/suggestions_repository.dart';

const _matchMargin = Duration(days: maxSuggestedDayDifference + 1);

const _claimReach = Duration(days: 3 * maxSuggestedDayDifference);

const _institutions = {
  'com.nu.production': Institution.nubank,
  'br.com.bb.android': Institution.bancoDoBrasil,
};

@immutable
class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.name,
    required this.amountCents,
    required this.installments,
    required this.date,
    required this.isTransfer,
    required this.accountId,
    required this.categoryId,
    required this.isAlreadyLaunched,
    required this.statement,
    required this.isHeld,
  });

  final String id;
  final String name;
  final int amountCents;
  final int installments;
  final DateTime date;
  final bool isTransfer;
  final String? accountId;
  final String? categoryId;
  final bool isAlreadyLaunched;
  final StatementCheck statement;
  final bool isHeld;

  bool get isCovered => statement == StatementCheck.leaves;

  bool get mayBeInStatement => statement == StatementCheck.warns;

  bool get needsConfirmation => isAlreadyLaunched || mayBeInStatement;
}

typedef _Reading = ({SuggestionRow row, DateTime date, String? accountId});

class ReviewQueue {
  ReviewQueue({
    required SuggestionsRepository suggestions,
    required TransactionsRepository transactions,
    required AccountsRepository accounts,
    required CategoriesRepository categories,
    required ImportBatchesRepository batches,
    required ManualEntryService manualEntry,
    required DateTime Function() clock,
  }) : _suggestions = suggestions,
       _transactions = transactions,
       _accounts = accounts,
       _categories = categories,
       _batches = batches,
       _manualEntry = manualEntry,
       _clock = clock;

  final SuggestionsRepository _suggestions;
  final TransactionsRepository _transactions;
  final AccountsRepository _accounts;
  final CategoriesRepository _categories;
  final ImportBatchesRepository _batches;
  final ManualEntryService _manualEntry;
  final DateTime Function() _clock;

  Stream<List<ReviewItem>> watch() =>
      _suggestions.watchQueueInputs().asyncMap((_) => read());

  Future<List<ReviewItem>> read() async => [
    for (final item in await _evaluate())
      if (!item.isCovered) item,
  ];

  Future<ReviewItem?> evaluate(
    String id, {
    String? accountId,
    String? categoryId,
  }) async {
    final items = await _evaluate(
      choice: (id: id, accountId: accountId, categoryId: categoryId),
    );
    return items.where((i) => i.id == id).firstOrNull;
  }

  Future<List<ReviewItem>> _evaluate({
    ({String id, String? accountId, String? categoryId})? choice,
  }) async {
    final rows = await _suggestions.pending();
    if (rows.isEmpty) return const [];
    final accounts = (await _accounts.active())
        .where((a) => a.kind.isImportable)
        .toList();
    final categoryIds = {
      for (final c in await _categories.all())
        if (!c.archived && c.nature == CategoryNature.expense) c.id,
    };
    final readMerchant = await _manualEntry.merchantReader();
    final coverage = coverageByAccount(await _batches.confirmedPeriods());
    final held = await _openPeriods();
    final readings = [
      for (final row in rows)
        _readingOf(
          row,
          accounts,
          chosen: row.id == choice?.id ? choice?.accountId : null,
        ),
    ];
    final launched = await _alreadyLaunched([
      for (final r in readings)
        if (!_isOutOfReach(r, coverage)) r,
    ], accounts);

    return [
      for (final (:row, :date, :accountId) in readings)
        _itemOf(
          row,
          date: date,
          accountId: accountId,
          merchant: readMerchant(row.merchant!),
          chosenCategoryId: [
            if (row.id == choice?.id) choice?.categoryId,
            row.chosenCategoryId,
          ].where(categoryIds.contains).firstOrNull,
          isAlreadyLaunched: launched.contains(row.id),
          statement: statementCheck(
            accountId: accountId,
            date: date,
            coveredUntilByAccount: coverage,
          ),
          isHeld: isHeldByOpenBatch(
            accountId: accountId,
            date: date,
            openPeriodEndByAccount: held,
          ),
        ),
    ];
  }

  ReviewItem _itemOf(
    SuggestionRow row, {
    required DateTime date,
    required String? accountId,
    required ({String cleanName, String? categoryId}) merchant,
    required String? chosenCategoryId,
    required bool isAlreadyLaunched,
    required StatementCheck statement,
    required bool isHeld,
  }) => ReviewItem(
    id: row.id,
    name: merchant.cleanName,
    amountCents: row.amountCents!,
    installments: row.installments,
    date: date,
    isTransfer: row.kind == BankNoticeKind.transferSent,
    accountId: accountId,
    categoryId: chosenCategoryId ?? merchant.categoryId,
    isAlreadyLaunched: isAlreadyLaunched,
    statement: statement,
    isHeld: isHeld,
  );

  _Reading _readingOf(
    SuggestionRow row,
    List<AccountRow> accounts, {
    String? chosen,
  }) {
    final usable = {for (final a in accounts) a.id};
    final explicit = [
      chosen,
      row.chosenAccountId,
    ].where(usable.contains).firstOrNull;
    return (
      row: row,
      date: _dayOf(row.postedAt),
      accountId: explicit ?? _onlyAccountFor(row, accounts),
    );
  }

  String? _onlyAccountFor(SuggestionRow row, List<AccountRow> accounts) {
    final institution = _institutions[row.package];
    if (institution == null) return null;
    return suggestionAccountId(
      institution: institution,
      type: _accountTypeOf(row.kind!),
      accounts: [
        for (final a in accounts)
          SuggestionAccount(
            id: a.id,
            kind: a.kind,
            institution: a.institution,
            archived: a.archived,
          ),
      ],
    );
  }

  DateTime _dayOf(DateTime postedAt) {
    final day = postedAt.toLocal().dateOnly;
    final today = _clock().dateOnly;
    return day.isAfter(today) ? today : day;
  }

  Future<Map<String, DateTime>> _openPeriods() async {
    final batch = await _batches.staging();
    final accountId = batch?.accountId;
    final end = batch?.periodEnd;
    return accountId == null || end == null ? const {} : {accountId: end};
  }

  bool _isOutOfReach(_Reading r, Map<String, DateTime> coverage) {
    final coveredUntil = coverage[r.accountId];
    return coveredUntil != null &&
        r.date.isBefore(coveredUntil.subtract(_claimReach));
  }

  Future<Set<String>> _alreadyLaunched(
    List<_Reading> pending,
    List<AccountRow> accounts,
  ) async {
    if (pending.isEmpty) return const {};
    final days = [for (final r in pending) r.date]..sort();
    final from = days.first.subtract(_matchMargin);
    final to = days.last.add(_matchMargin);
    final accepted = [
      for (final row in await _suggestions.acceptedSince(from))
        _readingOf(row, accounts),
    ];
    final entries = await _transactions.confirmedOrManualBetween(from, to);
    return alreadyLaunched(
      [
        for (final r in accepted) _purchaseOf(r, idPrefix: 'a:'),
        for (final r in pending) _purchaseOf(r, idPrefix: 'p:'),
      ],
      [
        for (final t in entries)
          if (t.type != TransactionType.billPayment) _entryOf(t),
      ],
    ).map((id) => id.substring(2)).toSet();
  }

  SuggestedPurchase _purchaseOf(_Reading r, {required String idPrefix}) =>
      SuggestedPurchase(
        id: '$idPrefix${r.row.id}',
        accountId: r.accountId,
        date: r.date,
        amountCents: r.row.amountCents!,
        installments: r.row.installments,
      );

  LaunchedEntry _entryOf(TransactionRow t) => LaunchedEntry(
    id: t.id,
    accountId: t.accountId,
    date: t.purchaseDate,
    amountCents: t.amountCents,
    installment: t.installmentNumber == null || t.installmentTotal == null
        ? null
        : Installment(t.installmentNumber!, t.installmentTotal!),
    reconciledWithId: t.origin == TransactionOrigin.manual
        ? t.reconciledWithId
        : null,
  );
}

NoticeAccountType _accountTypeOf(BankNoticeKind kind) => switch (kind) {
  BankNoticeKind.creditPurchase => NoticeAccountType.card,
  BankNoticeKind.debitPurchase ||
  BankNoticeKind.transferSent => NoticeAccountType.checking,
  BankNoticeKind.purchase => NoticeAccountType.open,
};

final reviewQueueServiceProvider = Provider(
  (ref) => ReviewQueue(
    suggestions: ref.watch(suggestionsRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    accounts: ref.watch(accountsRepositoryProvider),
    categories: ref.watch(categoriesRepositoryProvider),
    batches: ref.watch(importBatchesRepositoryProvider),
    manualEntry: ref.watch(manualEntryServiceProvider),
    clock: ref.watch(clockProvider),
  ),
);

final reviewQueueProvider = StreamProvider<List<ReviewItem>>(
  (ref) => ref.watch(reviewQueueServiceProvider).watch(),
);
