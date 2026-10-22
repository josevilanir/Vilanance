import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late String card;
  late Map<SystemCategory, String> cat;

  Future<void> insert(
    String id,
    String description,
    int cents, {
    TransactionOrigin origin = TransactionOrigin.manual,
    ReconciliationStatus? status = ReconciliationStatus.awaiting,
    String? reconciledWith,
    String? original,
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: card,
          batchId: Value(origin == TransactionOrigin.imported ? 'lote' : null),
          origin: origin,
          purchaseDate: DateTime.utc(2026, 10, 12),
          competence: YearMonth(2026, 10),
          originalDescription: Value(original),
          cleanDescription: description,
          amountCents: cents,
          type: TransactionType.purchase,
          categoryId: Value(cat[SystemCategory.leisure]),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: Value(
            origin == TransactionOrigin.manual ? status : null,
          ),
          reconciledWithId: Value(reconciledWith),
          createdAt: testToday,
        ),
      );

  Future<TransactionRow> rowById(String id) =>
      (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle();

  setUp(() async {
    db = openTestDatabase();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    cat = await CategoriesRepository(db).systemIds();
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'lote',
            accountId: Value(card),
            fileName: 'fatura-outubro.csv',
            fileHash: 'h',
            format: 'nubankCardCsv',
            status: BatchStatus.confirmed,
            periodStart: Value(DateTime.utc(2026, 9, 26)),
            periodEnd: Value(DateTime.utc(2026, 10, 25)),
            createdAt: testToday,
            confirmedAt: Value(testToday),
          ),
        );
  });

  Future<void> openDetail(WidgetTester tester, String description) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Transações').last);
    await settle(tester);
    await tester.tap(find.text(description));
    await settle(tester);
  }

  testWidgets('manual aberto: aguardando fatura e valor editável', (
    tester,
  ) async {
    await insert('m', 'Pizza', -4500);
    await openDetail(tester, 'Pizza');

    expect(find.text('Aguardando a fatura do Nubank Cartão'), findsOneWidget);
    expect(find.text('Valor'), findsOneWidget);
    expect(find.text('Lançado por você em 19/10'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('D01 trocar categoria pergunta o alcance e aplica', (
    tester,
  ) async {
    await insert('m', 'Pizza', -4500);
    await insert('m2', 'pizza', -3000);
    await openDetail(tester, 'Pizza');

    await tester.tap(find.text('Categoria'));
    await settle(tester);
    await tester.tap(find.text('Restaurantes e Delivery').last);
    await settle(tester);

    expect(
      find.text('Aplicar para outros lançamentos de “Pizza”?'),
      findsOneWidget,
    );
    expect(
      find.text('Muda os 2 lançamentos com esse nome e os próximos.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Todos'));
    await tester.tap(find.text('Aplicar'));
    await settle(tester);

    expect((await rowById('m')).categoryId, cat[SystemCategory.restaurants]);
    expect((await rowById('m2')).categoryId, cat[SystemCategory.restaurants]);
    expect(await db.select(db.merchantRules).get(), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('R11.10 importado unido: mostra o manual e "Separar" devolve', (
    tester,
  ) async {
    await insert(
      'i',
      'Cinemark',
      -8000,
      origin: TransactionOrigin.imported,
      original: 'CINEMARK SHOPPING',
    );
    await insert(
      'm',
      'Cinema',
      -8000,
      status: ReconciliationStatus.reconciled,
      reconciledWith: 'i',
    );
    await openDetail(tester, 'Cinemark');

    expect(
      find.text(r'Lançado por você em 12/10 como R$ 80,00 · Cinema'),
      findsOneWidget,
    );
    expect(find.text('CINEMARK SHOPPING'), findsOneWidget);
    expect(find.text('Valor'), findsNothing, reason: 'importado não edita');
    expect(find.text('Recebido em 19/10 · fatura-outubro.csv'), findsOneWidget);

    await tester.tap(find.text('Separar'));
    await settle(tester);

    expect(find.textContaining('Lançado por você em 12/10 como'), findsNothing);
    final manual = await rowById('m');
    expect(manual.reconciliationStatus, ReconciliationStatus.notFound);
    await unmountApp(tester);
  });

  testWidgets('R11.8 não encontrado: "Manter" volta a aguardar', (
    tester,
  ) async {
    await insert('m', 'Livro', -6000, status: ReconciliationStatus.notFound);
    await openDetail(tester, 'Livro');

    expect(find.text('Não apareceu na fatura de outubro'), findsOneWidget);
    await tester.tap(find.text('Manter'));
    await settle(tester);

    expect(find.text('Aguardando a fatura do Nubank Cartão'), findsOneWidget);
    expect(
      (await rowById('m')).reconciliationStatus,
      ReconciliationStatus.awaiting,
    );
    await unmountApp(tester);
  });

  testWidgets('excluir pelo detalhe volta para a lista', (tester) async {
    await insert('m', 'Pizza', -4500);
    await openDetail(tester, 'Pizza');

    await tester.tap(find.byTooltip('Excluir'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await settle(tester);

    expect(find.text('Nenhum lançamento encontrado.'), findsOneWidget);
    expect(await db.select(db.transactions).get(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('arquivadas continuam com o nome no que já foi lançado', (
    tester,
  ) async {
    await insert('m', 'Pizza', -4500);
    await (db.update(db.categories)
          ..where((c) => c.id.equals(cat[SystemCategory.leisure]!)))
        .write(const CategoriesCompanion(archived: Value(true)));
    await (db.update(db.accounts)..where((a) => a.id.equals(card))).write(
      const AccountsCompanion(archived: Value(true)),
    );
    await openDetail(tester, 'Pizza');
    expect(find.text('Lazer'), findsOneWidget);
    expect(find.text('Nubank Cartão'), findsWidgets);

    // Para escolher, a arquivada não é oferecida.
    await tester.tap(find.text('Categoria'));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Lazer'),
      ),
      findsNothing,
    );
    await unmountApp(tester);
  });
}
