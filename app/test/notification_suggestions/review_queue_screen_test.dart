import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart' show BackButton, SnackBar;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/home/presentation/home_screen.dart';
import 'package:vilanance/import_batches/data/import_batches_repository.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/notification_suggestions/application/review_queue.dart';
import 'package:vilanance/notification_suggestions/data/suggestions_repository.dart';
import 'package:vilanance/notification_suggestions/presentation/review_queue_screen.dart';
import 'package:vilanance/notification_suggestions/presentation/suggestion_tile.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';
import 'suggestion_fixtures.dart';

class _GatedTransactions extends TransactionsRepository {
  _GatedTransactions(super.db);

  bool isFailing = false;
  Completer<void>? gate;

  @override
  Future<void> insertManual(
    List<TransactionsCompanion> rows, {
    InstallmentGroupsCompanion? group,
  }) async {
    if (gate case final gate?) await gate.future;
    if (isFailing) throw StateError('disco cheio');
    await super.insertManual(rows, group: group);
  }
}

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late _GatedTransactions transactions;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    transactions = _GatedTransactions(db);
    cat = await CategoriesRepository(db).systemIds();
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(
      tester,
      db,
      overrides: [
        transactionsRepositoryProvider.overrideWithValue(transactions),
      ],
    );
    final toReview = find.textContaining('para revisar');
    await tester.scrollUntilVisible(
      toReview,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(toReview);
    await settle(tester);
    await tester.tap(toReview);
    await settle(tester);
    expect(find.byType(ReviewQueueScreen), findsOneWidget);
  }

  Future<List<TransactionRow>> rows() => db.select(db.transactions).get();

  Future<int> pending() async =>
      (await SuggestionsRepository(db).pending()).length;

  Future<void> swipe(
    WidgetTester tester,
    String name, {
    required bool isRight,
  }) async {
    await tester.timedDrag(
      find.text(name),
      Offset(isRight ? 320 : -320, 0),
      const Duration(milliseconds: 200),
    );
    await settle(tester);
  }

  Future<void> batch(String account, DateTime end, BatchStatus status) =>
      ImportBatchesRepository(db).insert(
        ImportBatchesCompanion.insert(
          id: 'lote',
          accountId: Value(account),
          fileName: 'f.csv',
          fileHash: 'h',
          format: 'nubankCardCsv',
          status: status,
          periodStart: Value(DateTime.utc(2026, 9, 26)),
          periodEnd: Value(end),
          createdAt: testToday,
        ),
      );

  testWidgets('T17 mostra nome, valor, data, conta, categoria e parcelas', (
    tester,
  ) async {
    await addAccount(db);
    await addAccount(db, name: 'NuConta', kind: AccountKind.checking);
    await addSuggestion(db, cents: 30000, installments: 3);
    await addSuggestion(
      db,
      merchant: 'MARIA SILVA',
      kind: BankNoticeKind.transferSent,
    );
    await open(tester);
    final transport = await CategoriesRepository(
      db,
    ).byId(cat[SystemCategory.transport]!);
    expect(find.text('Uber'), findsOneWidget);
    expect(find.text(formatBrl(30000)), findsOneWidget);
    expect(
      find.text('19/10 · ${transport!.name} · Nubank Cartão · 3x'),
      findsOneWidget,
    );
    expect(find.text('Enviado para Maria Silva'), findsOneWidget);
    expect(find.text('19/10 · Escolher categoria · NuConta'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T17 deslizar para a direita aceita, e desfaz', (tester) async {
    await addAccount(db);
    await addSuggestion(db);
    await open(tester);
    await swipe(tester, 'Uber', isRight: true);

    expect(await rows(), hasLength(1));
    expect(find.byType(SuggestionTile), findsNothing);
    expect(find.textContaining('Tudo revisado'), findsOneWidget);
    expect(find.text('Lançado'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(await rows(), isEmpty);
    expect(find.text('Uber'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T17 deslizar para a esquerda descarta, e desfaz', (
    tester,
  ) async {
    await addAccount(db);
    await addSuggestion(db);
    await open(tester);
    await swipe(tester, 'Uber', isRight: false);
    expect(await pending(), 0);
    expect(await rows(), isEmpty);
    expect(find.byType(SuggestionTile), findsNothing);

    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(await pending(), 1);
    expect(find.text('Uber'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T17 o Desfazer some depois de 5 segundos', (tester) async {
    await addAccount(db);
    await addSuggestion(db);
    await open(tester);
    await swipe(tester, 'Uber', isRight: false);
    await tester.pump(const Duration(milliseconds: 3500));
    expect(find.text('Desfazer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Desfazer'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R14.5 sem conta e categoria abre os seletores; fechar mantém', (
    tester,
  ) async {
    await addAccount(db, name: 'Cartão A');
    await addAccount(db, name: 'Cartão B');
    await addSuggestion(db, merchant: 'LOJA NOVA');
    await open(tester);

    await swipe(tester, 'Loja Nova', isRight: true);
    expect(find.text('De qual conta saiu?'), findsOneWidget);
    expect(find.text('Carteira'), findsNothing);
    await tester.tapAt(const Offset(200, 20));
    await settle(tester);
    expect(find.text('Loja Nova'), findsOneWidget);
    expect(await pending(), 1);

    await swipe(tester, 'Loja Nova', isRight: true);
    await tester.tap(find.text('Cartão B'));
    await settle(tester);
    expect(find.text('Categoria'), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await settle(tester);
    expect(await rows(), isEmpty);
    expect(find.text('Loja Nova'), findsOneWidget);

    await swipe(tester, 'Loja Nova', isRight: true);
    await tester.tap(find.text('Cartão B'));
    await settle(tester);
    final leisure = await CategoriesRepository(
      db,
    ).byId(cat[SystemCategory.leisure]!);
    await tester.tap(find.text(leisure!.name));
    await settle(tester);
    final row = (await rows()).single;
    expect(row.categoryId, leisure.id);
    expect(
      (await AccountsRepository(db).byId(row.accountId))!.name,
      'Cartão B',
    );
    await unmountApp(tester);
  });

  testWidgets('T17 tocar troca a categoria, que fica gravada', (tester) async {
    await addAccount(db);
    final id = await addSuggestion(db);
    await open(tester);
    final leisure = await CategoriesRepository(
      db,
    ).byId(cat[SystemCategory.leisure]!);
    await tester.tap(find.text('Uber'));
    await settle(tester);
    await tester.tap(find.text(leisure!.name));
    await settle(tester);
    expect(
      (await SuggestionsRepository(db).byId(id))!.chosenCategoryId,
      leisure.id,
    );
    expect(find.textContaining(leisure.name), findsOneWidget);
    expect(await rows(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R14.7 "Parece já lançado" pede confirmação', (tester) async {
    final card = await addAccount(db);
    await addSuggestion(db);
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'm',
            accountId: card,
            origin: TransactionOrigin.manual,
            purchaseDate: DateTime.utc(2026, 10, 19),
            competence: YearMonth(2026, 10),
            cleanDescription: 'Uber',
            amountCents: -1000,
            type: TransactionType.purchase,
            recordStatus: RecordStatus.confirmed,
            createdAt: testToday,
          ),
        );
    await open(tester);
    expect(find.text('Parece já lançado'), findsOneWidget);
    await swipe(tester, 'Uber', isRight: true);
    await tester.tap(find.text('Cancelar'));
    await settle(tester);
    expect(find.text('Lançar mesmo assim'), findsNothing);
    expect(await rows(), hasLength(1));
    expect(find.byType(SuggestionTile), findsOneWidget);

    await swipe(tester, 'Uber', isRight: true);
    await tester.tap(find.text('Lançar mesmo assim'));
    await settle(tester);
    expect(await rows(), hasLength(2));
    await unmountApp(tester);
  });

  testWidgets('R14.8 "Pode já estar no extrato" pede confirmação', (
    tester,
  ) async {
    final card = await addAccount(db);
    await batch(card, DateTime.utc(2026, 10, 20), BatchStatus.confirmed);
    await addSuggestion(db);
    await open(tester);
    expect(find.text('Pode já estar no extrato'), findsOneWidget);
    await swipe(tester, 'Uber', isRight: true);
    expect(find.text('Lançar mesmo assim'), findsOneWidget);
    expect(await rows(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R14.8 conta escolhida já coberta explica e não lança', (
    tester,
  ) async {
    final card = await addAccount(db, name: 'Cartão A');
    await addAccount(db, name: 'Cartão B');
    await batch(card, DateTime.utc(2026, 10, 30), BatchStatus.confirmed);
    await addSuggestion(db);
    await open(tester);
    await swipe(tester, 'Uber', isRight: true);
    await tester.tap(find.text('Cartão A'));
    await settle(tester);
    expect(find.textContaining('já está no extrato'), findsOneWidget);
    expect(await rows(), isEmpty);
    expect(find.byType(SuggestionTile), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R14.10 a retida diz o motivo e só dá para descartar', (
    tester,
  ) async {
    final card = await addAccount(db);
    await addSuggestion(db);
    await open(tester);
    await batch(card, DateTime.utc(2026, 10, 25), BatchStatus.staging);
    await settle(tester);
    expect(find.text('Aguardando o recebimento'), findsOneWidget);

    await swipe(tester, 'Uber', isRight: true);
    expect(await rows(), isEmpty);
    expect(find.byType(SuggestionTile), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await swipe(tester, 'Uber', isRight: false);
    expect(await pending(), 0);
    await unmountApp(tester);
  });

  testWidgets('T17 dois gestos seguidos não gravam duas vezes', (tester) async {
    await addAccount(db);
    await addSuggestion(db);
    await open(tester);
    transactions.gate = Completer();
    final tile = tester.widget<SuggestionTile>(find.byType(SuggestionTile));
    final first = tile.onAccept();
    final second = tile.onAccept();
    await settle(tester);
    transactions.gate!.complete();
    await settle(tester);
    expect(await second, isFalse);
    expect(await first, isTrue);
    expect(await rows(), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('T17 dois gestos seguidos abrem um seletor só', (tester) async {
    await addAccount(db);
    await addSuggestion(db, merchant: 'LOJA NOVA');
    await open(tester);
    final tile = tester.widget<SuggestionTile>(find.byType(SuggestionTile));
    unawaited(tile.onAccept());
    unawaited(tile.onAccept());
    await settle(tester);
    expect(find.text('Categoria', skipOffstage: false), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await settle(tester);
    expect(find.text('Categoria', skipOffstage: false), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T17 falha ao gravar devolve o item, com aviso', (tester) async {
    await addAccount(db);
    await addSuggestion(db);
    await open(tester);
    transactions.isFailing = true;
    await swipe(tester, 'Uber', isRight: true);
    expect(find.text('Uber'), findsOneWidget);
    expect(find.textContaining('Não consegui salvar'), findsOneWidget);
    expect(await pending(), 1);

    transactions.isFailing = false;
    await swipe(tester, 'Uber', isRight: true);
    expect(await rows(), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('R13.5 o modo discreto esconde os valores', (tester) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await addAccount(db);
    await addSuggestion(db, cents: 4321);
    await open(tester);
    expect(find.text('Uber'), findsOneWidget);
    expect(find.textContaining('43,21'), findsNothing);
    expect(find.text(formatBrl(4321, discreet: true)), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T17 sair antes de gravar não perde o Desfazer', (tester) async {
    await addAccount(db);
    await addSuggestion(db);
    await open(tester);
    transactions.gate = Completer();
    await swipe(tester, 'Uber', isRight: true);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byType(ReviewQueueScreen), findsNothing);
    transactions.gate!.complete();
    await settle(tester);
    expect(await rows(), hasLength(1));

    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(await rows(), isEmpty);
    expect(find.text('1 para revisar'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T17 um aviso não apaga o Desfazer da anterior', (tester) async {
    await addAccount(db);
    await addSuggestion(db);
    await addSuggestion(db, merchant: 'CINEMARK');
    await open(tester);
    await swipe(tester, 'Uber', isRight: false);
    transactions.isFailing = true;
    await swipe(tester, 'Cinemark', isRight: true);
    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(await pending(), 2);
    await unmountApp(tester);
  });

  testWidgets('T17 sem conta de banco explica onde criar', (tester) async {
    await addSuggestion(db);
    await open(tester);
    await swipe(tester, 'Uber', isRight: true);
    expect(find.textContaining('Nenhuma conta de banco'), findsOneWidget);
    expect(await pending(), 1);
    await unmountApp(tester);
  });

  testWidgets('T17 erro ao ler a fila aparece na tela', (tester) async {
    await addAccount(db);
    await addSuggestion(db);
    final queue = StreamController<List<ReviewItem>>();
    await pumpApp(
      tester,
      db,
      overrides: [reviewQueueProvider.overrideWith((ref) => queue.stream)],
    );
    queue.add(
      await ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      ).read(reviewQueueServiceProvider).read(),
    );
    await settle(tester);
    await tester.tap(find.text('1 para revisar'));
    await settle(tester);
    queue.addError(StateError('sem banco'));
    await settle(tester);
    expect(find.text('Não consegui ler as sugestões.'), findsOneWidget);
    await unmountApp(tester);
    unawaited(queue.close());
  });

  testWidgets('T17 fonte grande não corta o valor nem estoura', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await addAccount(db);
    await addSuggestion(
      db,
      merchant: 'SUPERMERCADO ATACADAO DA AVENIDA CENTRAL',
      cents: 123456789,
      installments: 12,
    );
    await open(tester);
    expect(tester.takeException(), isNull);
    final box = tester.getRect(find.text(formatBrl(123456789)));
    expect(box.right, lessThanOrEqualTo(412));
    await unmountApp(tester);
  });

  testWidgets('T17 o leitor de tela aceita e descarta sem deslizar', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await addAccount(db);
    await addSuggestion(db);
    await addSuggestion(db, merchant: 'CINEMARK');
    await open(tester);

    Future<void> act(String name, String label) async {
      final node = tester.getSemantics(find.text(name));
      tester.semantics.customAction(
        find.semantics.byPredicate((n) => n.id == node.id),
        CustomSemanticsAction(label: label),
      );
      await settle(tester);
    }

    await act('Uber', 'Aceitar');
    expect(await rows(), hasLength(1));
    expect(find.text('Uber'), findsNothing);
    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(await rows(), isEmpty);
    expect(find.text('Uber'), findsOneWidget);
    await act('Uber', 'Aceitar');
    await act('Cinemark', 'Descartar');
    expect(await pending(), 0);
    expect(await rows(), hasLength(1));
    handle.dispose();
    await unmountApp(tester);
  });
}
