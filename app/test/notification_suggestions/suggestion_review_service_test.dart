import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/import_batches/application/batch_confirmation_service.dart';
import 'package:vilanance/import_batches/application/batch_history_service.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/notification_suggestions/application/review_queue.dart';
import 'package:vilanance/notification_suggestions/application/suggestion_review_service.dart';
import 'package:vilanance/notification_suggestions/data/suggestions_repository.dart';
import 'package:vilanance/people/application/people_providers.dart';
import 'package:vilanance/people/application/person_summary.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/fake_statement_files.dart';
import '../support/test_database.dart';
import 'suggestion_fixtures.dart';

class _FailingTransactions extends TransactionsRepository {
  _FailingTransactions(super.db);

  bool isFailing = false;

  @override
  Future<void> insertManual(
    List<TransactionsCompanion> rows, {
    InstallmentGroupsCompanion? group,
  }) async {
    await super.insertManual(rows, group: group);
    if (isFailing) throw StateError('disco cheio');
  }
}

void main() {
  setUpAll(initDateFormats);

  final today = DateTime.utc(2026, 10, 19, 12);
  final october = YearMonth(2026, 10);
  final fatura = cardCsv([
    '2026-09-26,Ifd*Ifood,45.90',
    '2026-10-19,Uber *Trip,10.00',
  ]);

  late AppDatabase db;
  late ProviderContainer container;
  late _FailingTransactions transactions;
  late SuggestionReviewService service;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    transactions = _FailingTransactions(db);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
        transactionsRepositoryProvider.overrideWithValue(transactions),
      ],
    );
    service = container.read(suggestionReviewServiceProvider);
    cat = await CategoriesRepository(db).systemIds();
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<TransactionRow>> rows() => db.select(db.transactions).get();

  Future<SuggestionStatus> statusOf(String id) async =>
      (await SuggestionsRepository(db).byId(id))!.status;

  Future<List<ReviewItem>> queue() =>
      container.read(reviewQueueServiceProvider).read();

  Future<int> spent() async =>
      summarizeMonth(october, await transactions.ledgerFor(october)).spentCents;

  Matcher blocked(AcceptObstacle obstacle) => isA<SuggestionNotAccepted>()
      .having((r) => r.obstacle, 'obstacle', obstacle);

  Future<String> startBatch() async =>
      (await container.read(receiveServiceProvider).start(fatura)
              as ReceiveStarted)
          .batchId;

  Future<void> confirmBatch(String id) async {
    await container
        .read(batchReconciliationServiceProvider)
        .ensureReconciled(id);
    await container.read(batchConfirmationServiceProvider).confirm(id);
  }

  test('R14.3 aceitar cria um manual aguardando com tudo certo', () async {
    final card = await addAccount(db);
    final id = await addSuggestion(db, cents: 10000, installments: 3);
    final result = await service.accept(id) as SuggestionAccepted;

    final saved = await rows();
    expect({for (final r in saved) r.id}, result.transactionIds);
    expect([for (final r in saved) r.amountCents], [-3334, -3333, -3333]);
    for (final r in saved) {
      expect(r.origin, TransactionOrigin.manual);
      expect(r.recordStatus, RecordStatus.confirmed);
      expect(r.reconciliationStatus, ReconciliationStatus.awaiting);
      expect(r.purchaseDate, DateTime.utc(2026, 10, 19));
      expect(r.accountId, card);
      expect(r.categoryId, cat[SystemCategory.transport]);
      expect((r.cleanDescription, r.note), ('Uber', null));
    }
    expect(await statusOf(id), SuggestionStatus.accepted);
    expect(await queue(), isEmpty);
  });

  test('R14.3 R11 a aceita concilia com a fatura e conta uma vez', () async {
    await addAccount(db);
    await service.accept(await addSuggestion(db));
    expect(await spent(), 1000);

    await confirmBatch(await startBatch());

    expect(await spent(), 1000);
    final manual = (await rows()).singleWhere(
      (r) => r.origin == TransactionOrigin.manual,
    );
    expect(manual.reconciliationStatus, ReconciliationStatus.reconciled);
  });

  test('R19.9 Pix leva o favorecido só na observação', () async {
    await addAccount(db, name: 'NuConta', kind: AccountKind.checking);
    final id = await addSuggestion(
      db,
      merchant: 'MARIA SILVA',
      kind: BankNoticeKind.transferSent,
    );
    await service.accept(id, categoryId: cat[SystemCategory.leisure]);

    final row = (await rows()).single;
    final category = await CategoriesRepository(
      db,
    ).byId(cat[SystemCategory.leisure]!);
    expect(row.cleanDescription, category!.name);
    expect(row.note, 'Maria Silva');

    final charge = chargeOf(
      name: 'Ana',
      entries: [PersonEntry(row, -500)],
      currentMonth: october,
      categoryNames: [category.name],
    );
    expect(chargeText(charge).toLowerCase(), isNot(contains('maria')));
  });

  test('R14.3 sem conta ou categoria diz o que falta, sem gravar', () async {
    final id = await addSuggestion(db, merchant: 'LOJA NOVA');
    expect(await service.accept(id), blocked(AcceptObstacle.accountMissing));

    final wallet = await AccountsRepository(db).wallet();
    expect(
      await service.accept(id, accountId: wallet.id),
      blocked(AcceptObstacle.accountMissing),
    );

    final card = await addAccount(db);
    expect(await service.accept(id), blocked(AcceptObstacle.categoryMissing));
    expect(
      await service.accept(id, categoryId: cat[SystemCategory.salary]),
      blocked(AcceptObstacle.categoryMissing),
    );
    expect(await rows(), isEmpty);
    expect(await statusOf(id), SuggestionStatus.pending);

    await service.accept(
      id,
      accountId: card,
      categoryId: cat[SystemCategory.leisure],
    );
    final stored = (await SuggestionsRepository(db).byId(id))!;
    expect(stored.chosenAccountId, card);
    expect(stored.chosenCategoryId, cat[SystemCategory.leisure]);
  });

  test('R14.7 igual a um lançado só entra com confirmação', () async {
    await addAccount(db);
    await service.accept(await addSuggestion(db, merchant: 'UBER'));
    await db.delete(db.notificationSuggestions).go();
    final id = await addSuggestion(db);

    expect(await service.accept(id), blocked(AcceptObstacle.unconfirmed));
    expect(await rows(), hasLength(1));
    expect(
      await service.accept(id, isConfirmed: true),
      isA<SuggestionAccepted>(),
    );
    expect(await rows(), hasLength(2));
  });

  test('as regras valem com a conta escolhida na hora', () async {
    final first = await addAccount(db);
    final second = await addAccount(db, name: 'Outro cartão');
    final id = await addSuggestion(db);
    Future<void> batch(String status, DateTime end) => db
        .into(db.importBatches)
        .insertOnConflictUpdate(
          ImportBatchesCompanion.insert(
            id: 'lote',
            accountId: Value(first),
            fileName: 'f',
            fileHash: 'h',
            format: 'x',
            status: BatchStatus.values.byName(status),
            periodStart: Value(DateTime.utc(2026, 9, 26)),
            periodEnd: Value(end),
            createdAt: today,
          ),
        );

    await batch('staging', DateTime.utc(2026, 10, 25));
    expect(
      await service.accept(id, accountId: first, isConfirmed: true),
      blocked(AcceptObstacle.held),
    );
    await batch('confirmed', DateTime.utc(2026, 10, 25));
    expect(
      await service.accept(id, accountId: first, isConfirmed: true),
      blocked(AcceptObstacle.covered),
    );
    await batch('confirmed', DateTime.utc(2026, 10, 20));
    expect(
      await service.accept(id, accountId: first),
      blocked(AcceptObstacle.unconfirmed),
    );
    expect(await rows(), isEmpty);
    expect((await queue()).single.accountId, isNull);

    expect(
      await service.accept(id, accountId: second),
      isA<SuggestionAccepted>(),
    );
  });

  test('R14.7 vale com a conta escolhida na hora', () async {
    final first = await addAccount(db);
    final second = await addAccount(db, name: 'Outro cartão');
    final launched = await addSuggestion(db);
    await service.accept(launched, accountId: first);
    await db.delete(db.notificationSuggestions).go();
    final id = await addSuggestion(db);

    expect(
      await service.accept(id, accountId: first),
      blocked(AcceptObstacle.unconfirmed),
    );
    expect(
      await service.accept(id, accountId: second),
      isA<SuggestionAccepted>(),
    );
  });

  test('R14.3 escolha que não vale não é trocada em silêncio', () async {
    final archived = await addAccount(db, name: 'Antigo');
    await AccountsRepository(db).archive(archived);
    await addAccount(db);
    final id = await addSuggestion(db);

    expect(
      await service.accept(id, accountId: archived),
      blocked(AcceptObstacle.accountMissing),
    );
    expect(
      await service.accept(id, categoryId: cat[SystemCategory.salary]),
      blocked(AcceptObstacle.categoryMissing),
    );
    expect(await rows(), isEmpty);
  });

  test('R14.10 retida volta ao confirmar ou descartar o lote', () async {
    await addAccount(db);
    final id = await addSuggestion(
      db,
      cents: 777,
      postedAt: DateTime.utc(2026, 10, 18, 12),
    );
    final discarded = await startBatch();
    expect(await service.accept(id), blocked(AcceptObstacle.held));
    await container.read(receiveServiceProvider).discard(discarded);
    expect((await queue()).single.isHeld, isFalse);

    final confirmed = await startBatch();
    expect((await queue()).single.isHeld, isTrue);
    await confirmBatch(confirmed);
    final item = (await queue()).single;
    expect((item.isHeld, item.mayBeInStatement), (false, true));
  });

  test('R14.8 coberta volta ao desfazer o recebimento', () async {
    await addAccount(db);
    await addSuggestion(db, postedAt: DateTime.utc(2026, 10, 10, 12));
    final batch = await startBatch();
    await confirmBatch(batch);
    expect(await queue(), isEmpty);
    await container.read(batchHistoryServiceProvider).undo(batch);
    expect(await queue(), hasLength(1));
  });

  test('R14.3 aceitar duas vezes grava uma', () async {
    await addAccount(db);
    final id = await addSuggestion(db);
    final results = await Future.wait([service.accept(id), service.accept(id)]);
    expect(results.whereType<SuggestionAccepted>(), hasLength(1));
    expect(results, contains(blocked(AcceptObstacle.gone)));
    expect(await rows(), hasLength(1));
  });

  test('desfazer o aceite apaga o lançamento e devolve a sugestão', () async {
    await addAccount(db);
    final id = await addSuggestion(db, installments: 2);
    final accepted = await service.accept(id) as SuggestionAccepted;
    await service.undoAccept(id, accepted.transactionIds);
    expect(await rows(), isEmpty);
    expect(await db.select(db.installmentGroups).get(), isEmpty);
    expect(await statusOf(id), SuggestionStatus.pending);

    await service.accept(id);
    expect(await rows(), hasLength(2));
  });

  test('descartar tira da fila e desfazer devolve', () async {
    await addAccount(db);
    final id = await addSuggestion(db);
    expect(await service.discard(id), isTrue);
    expect(await service.discard(id), isFalse);
    expect(await queue(), isEmpty);
    expect(await service.accept(id), blocked(AcceptObstacle.gone));
    await service.undoDiscard(id);
    expect(await queue(), hasLength(1));
    expect(await rows(), isEmpty);
  });

  test('R14.3 falha no meio não grava nada', () async {
    await addAccount(db);
    final id = await addSuggestion(db);
    transactions.isFailing = true;
    await expectLater(service.accept(id), throwsStateError);
    expect(await rows(), isEmpty);
    expect(await statusOf(id), SuggestionStatus.pending);
  });

  test('R9.3 a última conta do + Lançar não muda', () async {
    await addAccount(db);
    await service.accept(await addSuggestion(db));
    expect((await SettingsRepository(db).get()).lastManualAccountId, isNull);
  });
}
