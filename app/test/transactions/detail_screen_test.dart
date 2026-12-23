import 'dart:async';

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
    String? account,
    TransactionOrigin origin = TransactionOrigin.manual,
    TransactionType type = TransactionType.purchase,
    SystemCategory category = SystemCategory.leisure,
    ReconciliationStatus? status = ReconciliationStatus.awaiting,
    String? reconciledWith,
    String? original,
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: account ?? card,
          batchId: Value(origin == TransactionOrigin.imported ? 'lote' : null),
          origin: origin,
          purchaseDate: DateTime.utc(2026, 10, 12),
          competence: YearMonth(2026, 10),
          originalDescription: Value(original),
          cleanDescription: description,
          amountCents: cents,
          type: type,
          categoryId: Value(cat[category]),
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

  testWidgets(
    'R11.12 manual na Carteira mostra "Dinheiro: não será conferido" sem ação',
    (tester) async {
      final wallet = await AccountsRepository(db).wallet();
      await insert(
        'w',
        'Feira',
        -3200,
        account: wallet.id,
        status: ReconciliationStatus.none,
      );
      await openDetail(tester, 'Feira');

      expect(find.text('Dinheiro: não será conferido'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Manter'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Mudar conta'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Excluir'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Separar'), findsNothing);
      await unmountApp(tester);
    },
  );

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

  testWidgets(
    'R7.2 sem outros com o mesmo nome não abre D01 e oferece "Criar regra"',
    (tester) async {
      await insert('m', 'Padaria Sol', -4500);
      await insert('o', 'Outro lugar', -3000);
      await openDetail(tester, 'Padaria Sol');

      await tester.tap(find.text('Categoria'));
      await settle(tester);
      await tester.tap(find.text('Restaurantes e Delivery').last);
      await settle(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect((await rowById('m')).categoryId, cat[SystemCategory.restaurants]);
      expect((await rowById('o')).categoryId, cat[SystemCategory.leisure]);
      expect(await db.select(db.merchantRules).get(), isEmpty);
      expect(find.text('Criar regra'), findsOneWidget);
      await unmountApp(tester);
    },
  );

  testWidgets(
    'R7.2 "Criar regra" após renomear e já fora do detalhe grava a regra com o nome antigo',
    (tester) async {
      await insert('m', 'Padaria Sol', -4500);
      await openDetail(tester, 'Padaria Sol');

      await tester.tap(find.text('Descrição'));
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('input-dialog-field')),
        'Lanche',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await settle(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect((await rowById('m')).cleanDescription, 'Lanche');
      expect(await db.select(db.merchantRules).get(), isEmpty);
      expect(find.text('Criar regra'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(find.text('EDITÁVEL'), findsNothing);
      expect(find.text('Lanche'), findsOneWidget);

      await tester.tap(find.text('Criar regra'));
      await settle(tester);

      expect(tester.takeException(), isNull);
      final rule = (await db.select(db.merchantRules).get()).single;
      expect(rule.pattern, merchantCore('Padaria Sol'));
      expect(rule.cleanName, 'Lanche');
      expect(rule.origin, RuleOrigin.user);
      await unmountApp(tester);
    },
  );

  testWidgets(
    'R7.6 gasto não oferece categoria de entrada e entrada não oferece de gasto',
    (tester) async {
      await insert('g', 'Pizza', -4500);
      await insert(
        'e',
        'Freela',
        50000,
        type: TransactionType.income,
        category: SystemCategory.freelance,
      );
      await openDetail(tester, 'Pizza');

      await tester.tap(find.text('Categoria'));
      await settle(tester);
      final sheet = find.byType(BottomSheet);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Restaurantes e Delivery'),
        ),
        findsOneWidget,
      );
      await tester.drag(
        find.descendant(of: sheet, matching: find.byType(ListView)),
        const Offset(0, -1500),
      );
      await settle(tester);
      expect(
        find.descendant(of: sheet, matching: find.text('Outros')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Salário')),
        findsNothing,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Outras Entradas')),
        findsNothing,
      );
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Outros')),
      );
      await settle(tester);

      await tester.tap(find.byType(BackButton));
      await settle(tester);
      await tester.tap(find.text('Freela'));
      await settle(tester);

      await tester.tap(find.text('Categoria'));
      await settle(tester);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Restaurantes e Delivery'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Salário'),
        ),
        findsOneWidget,
      );
      await unmountApp(tester);
    },
  );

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

  testWidgets(
    'R9.13 excluir pelo detalhe fecha sem diálogo e "Desfazer" devolve',
    (tester) async {
      await insert('m', 'Pizza', -4500);
      await openDetail(tester, 'Pizza');

      await tester.tap(find.byTooltip('Excluir'));
      await settle(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Nenhum lançamento encontrado.'), findsOneWidget);
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(find.text('Lançamento excluído'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Pizza'), findsOneWidget);
      expect((await rowById('m')).cleanDescription, 'Pizza');
      await unmountApp(tester);
    },
  );

  testWidgets('R9.13 excluir não fecha a tela aberta depois do detalhe', (
    tester,
  ) async {
    await insert('m', 'Pizza', -4500);
    await openDetail(tester, 'Pizza');
    final navigator = Navigator.of(tester.element(find.byTooltip('Excluir')));

    await tester.tap(find.byTooltip('Excluir'));
    navigator.pop();
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Text('outra tela')),
      ),
    );
    await settle(tester);

    expect(find.text('outra tela'), findsOneWidget);
    expect(await db.select(db.transactions).get(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets(
    'R9.13 e R11.8 "Excluir" do bloco de não encontrado fecha e desfaz',
    (tester) async {
      await insert('m', 'Livro', -6000, status: ReconciliationStatus.notFound);
      await openDetail(tester, 'Livro');

      expect(find.text('Não apareceu na fatura de outubro'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
      await settle(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Nenhum lançamento encontrado.'), findsOneWidget);
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(find.text('Lançamento excluído'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Livro'), findsOneWidget);
      expect(
        (await rowById('m')).reconciliationStatus,
        ReconciliationStatus.notFound,
      );
      await unmountApp(tester);
    },
  );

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
