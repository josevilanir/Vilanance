import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/import_batches/data/import_batches_repository.dart';
import 'package:vilanance/notification_suggestions/application/review_queue.dart';
import 'package:vilanance/notification_suggestions/data/suggestions_repository.dart';

import '../support/test_database.dart';
import 'suggestion_fixtures.dart';

void main() {
  final today = DateTime.utc(2026, 10, 19, 12);
  late AppDatabase db;
  late ReviewQueue queue;
  late SuggestionsRepository suggestions;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    addTearDown(container.dispose);
    queue = container.read(reviewQueueServiceProvider);
    suggestions = SuggestionsRepository(db);
    cat = await CategoriesRepository(db).systemIds();
  });
  tearDown(() => db.close());

  Future<ReviewItem> only() async => (await queue.read()).single;

  Future<void> entry(
    String id,
    String account, {
    int cents = -1000,
    DateTime? date,
    TransactionOrigin origin = TransactionOrigin.manual,
    TransactionType type = TransactionType.purchase,
    RecordStatus status = RecordStatus.confirmed,
    String? reconciledWithId,
  }) {
    final day = date ?? DateTime.utc(2026, 10, 19);
    return db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: id,
            accountId: account,
            origin: origin,
            purchaseDate: day,
            competence: YearMonth.of(day),
            cleanDescription: id,
            amountCents: cents,
            type: type,
            recordStatus: status,
            reconciledWithId: Value(reconciledWithId),
            createdAt: today,
          ),
        );
  }

  Future<void> batch(
    String account, {
    required DateTime end,
    BatchStatus status = BatchStatus.confirmed,
  }) => ImportBatchesRepository(db).insert(
    ImportBatchesCompanion.insert(
      id: 'lote',
      accountId: Value(account),
      fileName: 'f.csv',
      fileHash: 'h',
      format: 'nubankCardCsv',
      status: status,
      periodStart: Value(DateTime.utc(2026, 9, 26)),
      periodEnd: Value(end),
      createdAt: today,
    ),
  );

  test('R14.5 traz nome limpo, valor, dia local, conta e categoria', () async {
    final card = await addAccount(db);
    final lateNight = DateTime(2026, 10, 18, 23, 30);
    await addSuggestion(db, postedAt: lateNight, cents: 2500, installments: 2);
    final item = await only();
    expect(item.name, 'Uber');
    expect((item.amountCents, item.installments), (2500, 2));
    expect(item.date, DateTime.utc(2026, 10, 18));
    expect(item.accountId, card);
    expect(item.categoryId, cat[SystemCategory.transport]);
    expect(item.needsConfirmation || item.isHeld || item.isCovered, isFalse);
  });

  test('R14.3 aviso com data à frente do relógio fica em hoje', () async {
    await addSuggestion(db, postedAt: DateTime.utc(2026, 10, 22, 12));
    expect((await only()).date, DateTime.utc(2026, 10, 19));
  });

  test('R14.3 a conta sai do banco e do tipo', () async {
    final card = await addAccount(db);
    final checking = await addAccount(
      db,
      name: 'NuConta',
      kind: AccountKind.checking,
    );
    final bbCard = await addAccount(
      db,
      name: 'BB',
      institution: Institution.bancoDoBrasil,
    );
    final expected = {
      await addSuggestion(db): card,
      await addSuggestion(db, kind: BankNoticeKind.debitPurchase): checking,
      await addSuggestion(db, kind: BankNoticeKind.transferSent): checking,
      await addSuggestion(
        db,
        kind: BankNoticeKind.purchase,
        package: bbPackage,
      ): bbCard,
    };
    expect({for (final i in await queue.read()) i.id: i.accountId}, expected);
  });

  test('R14.3 conta arquivada conta como não escolhida', () async {
    final first = await addAccount(db);
    final second = await addAccount(db, name: 'Outro');
    final id = await addSuggestion(db);
    expect((await only()).accountId, isNull);

    await suggestions.chooseAccount(id, first);
    expect((await only()).accountId, first);
    await AccountsRepository(db).archive(first);
    expect((await only()).accountId, second);
    await AccountsRepository(db).archive(second);
    expect((await only()).accountId, isNull);
  });

  test('R14.5 a escolhida vence a regra; arquivada não vale', () async {
    final id = await addSuggestion(db);
    final leisure = cat[SystemCategory.leisure]!;
    await suggestions.chooseCategory(id, leisure);
    expect((await only()).categoryId, leisure);

    await (db.update(db.categories)..where((c) => c.id.equals(leisure))).write(
      const CategoriesCompanion(archived: Value(true)),
    );
    expect((await only()).categoryId, cat[SystemCategory.transport]);
  });

  test('R14.7 dois iguais com um só lançado marcam um só', () async {
    final card = await addAccount(db);
    await addSuggestion(db);
    await addSuggestion(db);
    await entry('m', card);
    final items = await queue.read();
    expect(items.where((i) => i.isAlreadyLaunched), hasLength(1));
  });

  test('R14.7 o par conciliado conta como um lançamento só', () async {
    final card = await addAccount(db);
    await addSuggestion(db);
    await addSuggestion(db);
    await entry('m', card, reconciledWithId: 'i');
    await entry(
      'i',
      card,
      origin: TransactionOrigin.imported,
      reconciledWithId: 'm',
    );
    final items = await queue.read();
    expect(items.where((i) => i.isAlreadyLaunched), hasLength(1));
  });

  test('R14.7 o lançado por uma aceita não marca a compra igual', () async {
    final card = await addAccount(db);
    for (var n = 0; n < 6; n++) {
      final accepted = await addSuggestion(db);
      await suggestions.changeStatus(
        accepted,
        from: SuggestionStatus.pending,
        to: SuggestionStatus.accepted,
      );
      await entry('m$n', card);
    }
    await addSuggestion(db);
    expect((await only()).isAlreadyLaunched, isFalse);

    await entry('outro', card);
    expect((await only()).isAlreadyLaunched, isTrue);
  });

  test('R14.7 staging e pagamento de fatura não contam', () async {
    final card = await addAccount(db);
    await addSuggestion(db);
    await entry(
      's',
      card,
      status: RecordStatus.staging,
      origin: TransactionOrigin.imported,
    );
    await entry('p', card, type: TransactionType.billPayment);
    expect((await only()).isAlreadyLaunched, isFalse);
  });

  test('R14.7 o manual do recebimento aberto conta como lançado', () async {
    final card = await addAccount(db);
    await addSuggestion(db);
    await entry('m', card, status: RecordStatus.staging);
    expect((await only()).isAlreadyLaunched, isTrue);
  });

  test('R14.8 a coberta fica com a linha do extrato que é dela', () async {
    final card = await addAccount(db);
    await addSuggestion(db, postedAt: DateTime.utc(2026, 10, 13, 12));
    await addSuggestion(db, postedAt: DateTime.utc(2026, 10, 15, 12));
    await batch(card, end: DateTime.utc(2026, 10, 17));
    await entry(
      'i',
      card,
      origin: TransactionOrigin.imported,
      date: DateTime.utc(2026, 10, 13),
    );
    expect((await only()).isAlreadyLaunched, isFalse);
  });

  test('R14.8 mudança gravada durante a primeira leitura aparece', () async {
    final seen = <List<ReviewItem>>[];
    final subscription = queue.watch().listen(seen.add);
    addTearDown(() => unawaited(subscription.cancel()));
    await addSuggestion(db);
    await pumpEventQueue();
    expect(seen.last, hasLength(1));
  });

  test('R14.8 coberta some e volta; nos 3 últimos dias avisa', () async {
    final card = await addAccount(db);
    await addSuggestion(db, postedAt: DateTime.utc(2026, 10, 14, 12));
    await batch(card, end: DateTime.utc(2026, 10, 18));
    expect(await queue.read(), isEmpty);

    final batches = ImportBatchesRepository(db);
    await batches.update(
      'lote',
      ImportBatchesCompanion(periodEnd: Value(DateTime.utc(2026, 10, 17))),
    );
    expect((await only()).mayBeInStatement, isTrue);

    await batches.update(
      'lote',
      const ImportBatchesCompanion(status: Value(BatchStatus.undone)),
    );
    expect((await only()).needsConfirmation, isFalse);
  });

  test('R14.10 lote em staging retém até o fim do período dele', () async {
    final card = await addAccount(db);
    final inside = await addSuggestion(
      db,
      postedAt: DateTime.utc(2026, 10, 17, 12),
    );
    await addSuggestion(db, postedAt: DateTime.utc(2026, 10, 18, 12));
    await batch(
      card,
      end: DateTime.utc(2026, 10, 17),
      status: BatchStatus.staging,
    );
    final held = (await queue.read()).where((i) => i.isHeld);
    expect([for (final i in held) i.id], [inside]);
  });

  test('R14.8 a fila relê quando lote, conta ou lançamento mudam', () async {
    final card = await addAccount(db);
    await addSuggestion(db);
    final seen = <List<ReviewItem>>[];
    final subscription = queue.watch().listen(seen.add);
    addTearDown(() => unawaited(subscription.cancel()));
    await pumpEventQueue();
    expect(seen.last.single.isAlreadyLaunched, isFalse);

    await entry('m', card);
    await pumpEventQueue();
    expect(seen.last.single.isAlreadyLaunched, isTrue);

    await batch(card, end: DateTime.utc(2026, 10, 30));
    await pumpEventQueue();
    expect(seen.last, isEmpty);
  });
}
