import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:uuid/uuid.dart';

import '../../database/app_database.dart';

const maxUnreadNotices = 20;
const unreadNoticeRetention = Duration(days: 30);

class SuggestionsRepository {
  SuggestionsRepository(this._db, {Uuid uuid = const Uuid()}) : _uuid = uuid;

  final AppDatabase _db;
  final Uuid _uuid;

  Future<bool> saveUnderstood({
    required String noticeKey,
    required String package,
    required String fingerprint,
    required DateTime postedAt,
    required int amountCents,
    required String merchant,
    required BankNoticeKind kind,
    int installments = 1,
    DateTime? now,
  }) => _insertIfNew(
    NotificationSuggestionsCompanion.insert(
      id: _uuid.v4(),
      noticeKey: noticeKey,
      package: package,
      fingerprint: fingerprint,
      postedAt: postedAt.toUtc(),
      status: SuggestionStatus.pending,
      amountCents: Value(amountCents),
      merchant: Value(merchant),
      kind: Value(kind),
      installments: Value(installments),
      createdAt: (now ?? DateTime.now()).toUtc(),
    ),
  );

  Future<bool> saveUnread({
    required String noticeKey,
    required String package,
    required String fingerprint,
    required DateTime postedAt,
    required String rawText,
    DateTime? now,
  }) => _insertIfNew(
    NotificationSuggestionsCompanion.insert(
      id: _uuid.v4(),
      noticeKey: noticeKey,
      package: package,
      fingerprint: fingerprint,
      postedAt: postedAt.toUtc(),
      status: SuggestionStatus.unread,
      rawText: Value(rawText),
      createdAt: (now ?? DateTime.now()).toUtc(),
    ),
  );

  Future<List<NoticeStamp>> stampsLike({
    required String noticeKey,
    required String fingerprint,
  }) async {
    final rows =
        await (_db.select(_db.notificationSuggestions)..where(
              (s) =>
                  s.noticeKey.equals(noticeKey) |
                  s.fingerprint.equals(fingerprint),
            ))
            .get();
    return [
      for (final r in rows)
        NoticeStamp(
          noticeKey: r.noticeKey,
          package: r.package,
          fingerprint: r.fingerprint,
          postedAt: r.postedAt,
        ),
    ];
  }

  Stream<List<SuggestionRow>> watchPending() =>
      _newestFirst(SuggestionStatus.pending).watch();

  Future<List<SuggestionRow>> pending() =>
      _newestFirst(SuggestionStatus.pending).get();

  Future<List<SuggestionRow>> acceptedSince(DateTime from) => (_newestFirst(
    SuggestionStatus.accepted,
  )..where((s) => s.postedAt.isBiggerOrEqualValue(from.toUtc()))).get();

  Stream<void> watchQueueInputs() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.notificationSuggestions,
          _db.transactions,
          _db.importBatches,
          _db.accounts,
          _db.categories,
          _db.merchantRules,
        },
      )
      .watch();

  Stream<List<SuggestionRow>> watchUnread() =>
      _newestFirst(SuggestionStatus.unread).watch();

  Future<SuggestionRow?> byId(String id) => (_db.select(
    _db.notificationSuggestions,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<bool> changeStatus(
    String id, {
    required SuggestionStatus from,
    required SuggestionStatus to,
  }) async {
    final changed =
        await (_db.update(_db.notificationSuggestions)
              ..where((s) => s.id.equals(id) & s.status.equalsValue(from)))
            .write(NotificationSuggestionsCompanion(status: Value(to)));
    return changed > 0;
  }

  Future<void> chooseAccount(String id, String accountId) => _write(
    id,
    NotificationSuggestionsCompanion(chosenAccountId: Value(accountId)),
  );

  Future<void> chooseCategory(String id, String categoryId) => _write(
    id,
    NotificationSuggestionsCompanion(chosenCategoryId: Value(categoryId)),
  );

  Future<void> pruneUnread({required DateTime now}) =>
      _db.transaction(() async {
        final oldestKept = now.toUtc().subtract(unreadNoticeRetention);
        final unread = await _newestFirst(SuggestionStatus.unread).get();
        final expired = [
          for (final (index, row) in unread.indexed)
            if (index >= maxUnreadNotices || row.postedAt.isBefore(oldestKept))
              row.id,
        ];
        await (_db.delete(
          _db.notificationSuggestions,
        )..where((s) => s.id.isIn(expired))).go();
      });

  Future<bool> _insertIfNew(NotificationSuggestionsCompanion row) async {
    final inserted = await _db
        .into(_db.notificationSuggestions)
        .insertReturningOrNull(row, mode: InsertMode.insertOrIgnore);
    return inserted != null;
  }

  SimpleSelectStatement<$NotificationSuggestionsTable, SuggestionRow>
  _newestFirst(SuggestionStatus status) =>
      _db.select(_db.notificationSuggestions)
        ..where((s) => s.status.equalsValue(status))
        ..orderBy([(s) => OrderingTerm.desc(s.postedAt)]);

  Future<void> _write(String id, NotificationSuggestionsCompanion changes) =>
      (_db.update(
        _db.notificationSuggestions,
      )..where((s) => s.id.equals(id))).write(changes);
}
