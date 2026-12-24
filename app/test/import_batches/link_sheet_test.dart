import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/import_batches/application/staged_batch.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/import_batches/presentation/pair_tiles.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/shell/router.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/app_fonts.dart';
import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 30, 12);

final reconcileFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-12,PAG*BARDOZE,88.00',
  '2026-10-20,Uber *Trip,25.00',
]);

final pairedOnlyFile = cardCsv([
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-12,PAG*BARDOZE,88.00',
]);

const linkFailed = 'Não consegui vincular.';
const unlinkFailed = 'Não consegui desfazer o vínculo.';
const emptySheet = 'Nenhum gasto deste arquivo pode ser vinculado.';
const unlinkLabel = 'Desfazer vínculo';

class CountingReconciliation extends BatchReconciliationService {
  CountingReconciliation(Ref ref)
    : super(
        batches: ref.watch(importBatchesRepositoryProvider),
        transactions: ref.watch(transactionsRepositoryProvider),
        categories: ref.watch(categoriesRepositoryProvider),
        inTransaction: ref.watch(appDatabaseProvider).transaction,
        clock: ref.watch(clockProvider),
      );

  var links = 0;
  Completer<void>? gate;
  var unlinks = 0;

  @override
  Future<void> link({
    required String batchId,
    required String importedId,
    required String manualId,
  }) async {
    links++;
    await gate?.future;
    return super.link(
      batchId: batchId,
      importedId: importedId,
      manualId: manualId,
    );
  }

  @override
  Future<void> unlink(String importedId) {
    unlinks++;
    return super.unlink(importedId);
  }
}

Future<List<String>> capturingLogs(Future<void> Function() body) async {
  final logs = <String>[];
  final original = debugPrint;
  debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
  try {
    await body();
  } finally {
    debugPrint = original;
  }
  return logs;
}

void expectOnOneLine(WidgetTester tester, Finder finder, {String? word}) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  final text = paragraph.text.toPlainText();
  final start = word == null ? 0 : text.indexOf(word);
  expect(start, isNonNegative);
  final end = word == null ? text.length : start + word.length;
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: end),
  );
  expect(paragraph.didExceedMaxLines, isFalse);
  expect(boxes.map((b) => b.top.round()).toSet(), hasLength(1));
}

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String card;
  late Map<SystemCategory, String> cat;

  Future<void> manual(
    String id,
    String name,
    int cents,
    int day, {
    int? installmentTotal,
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: card,
          origin: TransactionOrigin.manual,
          purchaseDate: DateTime.utc(2026, 10, day),
          competence: YearMonth(2026, 10),
          cleanDescription: name,
          amountCents: -cents,
          type: TransactionType.purchase,
          categoryId: Value(cat[SystemCategory.leisure]),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.awaiting),
          installmentNumber: Value(installmentTotal == null ? null : 1),
          installmentTotal: Value(installmentTotal),
          createdAt: DateTime.utc(2026, 10, day),
        ),
      );

  Future<void> seed(Map<String, (String, int, int)> manuals) async {
    db = openTestDatabase();
    cat = await CategoriesRepository(db).systemIds();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 1),
    );
    for (final MapEntry(:key, :value) in manuals.entries) {
      await manual(key, value.$1, value.$2, value.$3);
    }
  }

  Future<void> reachResult(
    WidgetTester tester,
    StatementFile file, {
    List<Override> overrides = const [],
  }) async {
    await pumpApp(
      tester,
      db,
      today: today,
      files: FakeStatementFileSource()..nextPick = file,
      overrides: overrides,
    );
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
    await tester.tap(find.text('Escolher arquivo'));
    await settle(tester);
  }

  Future<void> see(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(text));
    await settle(tester);
  }

  Future<void> openSheet(WidgetTester tester) async {
    await see(tester, 'Vincular');
    await tester.tap(find.text('Vincular'));
    await settle(tester);
  }

  final sheet = find.byType(BottomSheet);
  Finder inSheet(Finder finder) => find.descendant(of: sheet, matching: finder);

  Future<List<TransactionRow>> pairedWith(String manualId) => (db.select(
    db.transactions,
  )..where((t) => t.reconciledWithId.equals(manualId))).get();

  Future<TransactionRow> imported(String original) => (db.select(
    db.transactions,
  )..where((t) => t.originalDescription.equals(original))).getSingle();

  Future<String> importedText(String original) async =>
      (await imported(original)).cleanDescription;

  group('R11.13 Vincular pela tela', () {
    setUp(
      () => seed({
        'cinema': ('Cinema', 3750, 4),
        'bar': ('Bar do Zé', 8000, 12),
        'online': ('Compra online', 15000, 10),
        'tenis': ('Tênis', 30000, 28),
      }),
    );

    testWidgets(
      'lista do mais próximo ao mais distante e vincula o escolhido',
      (tester) async {
        await reachResult(tester, reconcileFile);
        await openSheet(tester);

        expect(sheet, findsOneWidget);
        expect(inSheet(find.text('Compra online')), findsOneWidget);
        expect(inSheet(find.textContaining('R\$ 150,00')), findsWidgets);
        expect(
          inSheet(find.textContaining(dayMonth(DateTime.utc(2026, 10, 10)))),
          findsWidgets,
        );
        final uber = inSheet(find.text(await importedText('Uber *Trip')));
        final ifood = inSheet(find.text(await importedText('Ifd*Ifood')));
        expect(uber, findsOneWidget);
        expect(ifood, findsOneWidget);
        expect(
          tester.getTopLeft(uber).dy,
          lessThan(tester.getTopLeft(ifood).dy),
        );
        expect(inSheet(find.text('− R\$ 125,00')), findsOneWidget);
        expect(inSheet(find.text('− R\$ 104,10')), findsOneWidget);
        expect(inSheet(find.text('Cinemark Iguatemi')), findsNothing);

        await tester.tap(uber);
        await settle(tester);

        expect(sheet, findsNothing);
        final pair = (await pairedWith('online')).single;
        expect(pair.originalDescription, 'Uber *Trip');
        expect(pair.pairKind, PairKind.linked);
        expect(find.text('Vincular'), findsNothing);
        expect(find.byTooltip('Sair'), findsOneWidget);
        await unmountApp(tester);
      },
    );

    testWidgets('quem já foi mantido não mostra o Vincular', (tester) async {
      await reachResult(tester, reconcileFile);
      await see(tester, 'Manter');
      await tester.tap(find.text('Manter'));
      await settle(tester);

      expect(find.text('Vincular'), findsNothing);
      expect(find.text('Mantido: continua contando'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('sem gasto possível, a folha avisa', (tester) async {
      await reachResult(tester, pairedOnlyFile);
      await openSheet(tester);

      expect(inSheet(find.text(emptySheet)), findsOneWidget);
      expect(inSheet(find.text('Compra online')), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('falha ao vincular avisa em português claro e não grava', (
      tester,
    ) async {
      await reachResult(tester, reconcileFile);
      await openSheet(tester);
      final uberText = await importedText('Uber *Trip');
      await (db.delete(
        db.transactions,
      )..where((t) => t.originalDescription.equals('Uber *Trip'))).go();

      final logs = await capturingLogs(() async {
        await tester.tap(inSheet(find.text(uberText)));
        await settle(tester);
      });

      expect(tester.takeException(), isNull);
      expect(find.text(linkFailed), findsOneWidget);
      expect(find.textContaining('StateError'), findsNothing);
      expect(logs.single, startsWith('Falha ao vincular: StateError'));
      expect(await pairedWith('online'), isEmpty);
      expect(find.byTooltip('Sair'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('dois toques seguidos vinculam uma vez e não fecham a tela', (
      tester,
    ) async {
      await reachResult(
        tester,
        reconcileFile,
        overrides: [
          batchReconciliationServiceProvider.overrideWith(
            CountingReconciliation.new,
          ),
        ],
      );
      await openSheet(tester);
      final spy =
          ProviderScope.containerOf(
                tester.element(find.byType(VilananceApp)),
              ).read(batchReconciliationServiceProvider)
              as CountingReconciliation;
      final uber = inSheet(find.text(await importedText('Uber *Trip')));

      await tester.tap(uber);
      await tester.tap(uber);
      await settle(tester);

      expect(spy.links, 1);
      expect(sheet, findsNothing);
      expect(find.byTooltip('Sair'), findsOneWidget);
      expect((await pairedWith('online')).single.pairKind, PairKind.linked);
      await unmountApp(tester);
    });

    testWidgets('fechar a folha durante a gravação não fecha a tela', (
      tester,
    ) async {
      await reachResult(
        tester,
        reconcileFile,
        overrides: [
          batchReconciliationServiceProvider.overrideWith(
            CountingReconciliation.new,
          ),
        ],
      );
      await openSheet(tester);
      final spy =
          ProviderScope.containerOf(
                tester.element(find.byType(VilananceApp)),
              ).read(batchReconciliationServiceProvider)
              as CountingReconciliation;
      final gate = spy.gate = Completer<void>();

      await tester.tap(inSheet(find.text(await importedText('Uber *Trip'))));
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      expect(sheet, findsNothing);
      gate.complete();
      await settle(tester);

      expect(find.byTooltip('Sair'), findsOneWidget);
      expect((await pairedWith('online')).single.pairKind, PairKind.linked);
      await unmountApp(tester);
    });

    testWidgets('botão e item da lista são botões para o leitor de tela', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await reachResult(tester, reconcileFile);
      await see(tester, 'Vincular');
      expect(
        tester.getSemantics(find.widgetWithText(TextButton, 'Vincular')),
        isSemantics(isButton: true, hasTapAction: true),
      );
      await tester.tap(find.text('Vincular'));
      await settle(tester);

      final item = find.ancestor(
        of: inSheet(find.text(await importedText('Uber *Trip'))),
        matching: find.byType(MergeSemantics),
      );
      expect(
        tester.getSemantics(item.first),
        isSemantics(isButton: true, hasTapAction: true),
      );
      handle.dispose();
      await unmountApp(tester);
    });

    testWidgets('modo discreto esconde valores e diferença', (tester) async {
      await SettingsRepository(
        db,
      ).update(const AppSettingsCompanion(discreetMode: Value(true)));
      await reachResult(tester, reconcileFile);
      await openSheet(tester);

      expect(
        inSheet(find.text(await importedText('Uber *Trip'))),
        findsOneWidget,
      );
      expect(inSheet(find.textContaining('125,00')), findsNothing);
      expect(inSheet(find.textContaining('104,10')), findsNothing);
      expect(inSheet(find.textContaining('25,00')), findsNothing);
      expect(inSheet(find.textContaining('150,00')), findsNothing);
      expect(inSheet(find.textContaining('R\$ ••••')), findsWidgets);
      expect(inSheet(find.textContaining('mesmo valor')), findsNothing);
      await unmountApp(tester);
    });
  });

  group('R11.13 Vincular, folha longa', () {
    final longFile = cardCsv([
      for (var i = 1; i <= 58; i++)
        '${DateTime.utc(2026, 9, 1).add(Duration(days: i - 1)).toIso8601String().substring(0, 10)},'
            'Gasto ${i.toString().padLeft(2, '0')},${10 + i}.00',
    ]);

    setUp(() => seed({'online': ('Compra online', 15000, 10)}));

    testWidgets('a lista é montada sob demanda e rola até o mais distante', (
      tester,
    ) async {
      await reachResult(tester, longFile);
      await openSheet(tester);

      expect(inSheet(find.text('Gasto 01')), findsNothing);
      expect(inSheet(find.byType(InkWell)).evaluate().length, lessThan(30));

      await tester.dragUntilVisible(
        inSheet(find.text('Gasto 01')),
        inSheet(find.byType(Scrollable)).first,
        const Offset(0, -200),
      );
      expect(inSheet(find.text('Gasto 01')), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('R11.13 Vincular, parcelas e leitura', () {
    final installmentFile = cardCsv([
      '2026-10-01,Padaria Real,12.00',
      '2026-10-28,Magalu,1500.00',
    ]);

    testWidgets('mostra o aviso de parcelamento do candidato', (tester) async {
      db = openTestDatabase();
      cat = await CategoriesRepository(db).systemIds();
      card = await AccountsRepository(db).create(
        name: 'Nubank Cartão',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        now: DateTime.utc(2026, 1, 1),
      );
      await manual('online', 'Compra online', 15000, 10, installmentTotal: 10);
      await reachResult(tester, installmentFile);
      await openSheet(tester);

      expect(
        inSheet(find.text('Lançado parcelado em 10x, veio à vista')),
        findsNWidgets(2),
      );
      expect(inSheet(find.text('mesmo valor')), findsOneWidget);
      await unmountApp(tester);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('legível a 320 dp com a fonte a ${scale * 100}%', (
        tester,
      ) async {
        db = openTestDatabase();
        cat = await CategoriesRepository(db).systemIds();
        card = await AccountsRepository(db).create(
          name: 'Nubank Cartão',
          institution: Institution.nubank,
          kind: AccountKind.creditCard,
          now: DateTime.utc(2026, 1, 1),
        );
        await manual('online', 'Compra online com nome comprido', 15000, 10);
        final file = cardCsv([
          '2026-10-04,Padaria Real,12.00',
          '2026-10-18,Supermercado Hortifruti Bom Preco Atacado,210.00',
        ]);
        await reachResult(tester, file);
        tester.view.physicalSize = const Size(320 * 3, 915 * 3);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await settle(tester);
        await openSheet(tester);

        final name = await importedText(
          'Supermercado Hortifruti Bom Preco Atacado',
        );
        final item = inSheet(find.text(name));
        expect(item, findsOneWidget);
        expectOnOneLine(tester, item, word: 'Hortifruti');
        expectOnOneLine(tester, item, word: 'Supermercado');
        expectOnOneLine(tester, inSheet(find.text('+ R\$ 60,00')));
        final launched = inSheet(find.text('Compra online com nome comprido'));
        expectOnOneLine(tester, launched, word: 'comprido');
        await unmountApp(tester);
      });
    }
  });

  group('Desfazer vínculo (LinkedPairCard)', () {
    late ProviderContainer container;
    late CountingReconciliation spy;
    late StagedPair pair;

    Future<void> prepare(StatementFile file, String original) async {
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => today),
          batchReconciliationServiceProvider.overrideWith(
            CountingReconciliation.new,
          ),
        ],
      );
      spy =
          container.read(batchReconciliationServiceProvider)
              as CountingReconciliation;
      final batchId =
          (await container.read(receiveServiceProvider).start(file))
              as ReceiveStarted;
      await spy.ensureReconciled(batchId.batchId);
      final importedId = (await TransactionsRepository(db).byBatch(
        batchId.batchId,
      )).singleWhere((r) => r.originalDescription == original).id;
      await spy.link(
        batchId: batchId.batchId,
        importedId: importedId,
        manualId: 'online',
      );
      pair = (await spy.read(batchId.batchId)).linked.single;
      spy
        ..links = 0
        ..unlinks = 0;
    }

    Future<void> mountCard(WidgetTester tester) async {
      await pumpApp(tester, db, today: today);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildTheme(Brightness.light),
            home: Scaffold(
              body: SingleChildScrollView(child: LinkedPairCard(pair: pair)),
            ),
          ),
        ),
      );
      await settle(tester);
    }

    Future<void> unmountCard(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      container.dispose();
      await unmountApp(tester);
    }

    setUp(() async {
      await seed({'online': ('Compra online', 15000, 10)});
      await prepare(reconcileFile, 'Uber *Trip');
    });

    testWidgets('mostra o lançado, a fatura e a diferença', (tester) async {
      await mountCard(tester);

      expect(find.text('Compra online'), findsOneWidget);
      expect(find.text('Lançado R\$ 150,00 em 10/10'), findsOneWidget);
      expect(
        find.text('Fatura R\$ 25,00 em 20/10 · Uber *Trip'),
        findsOneWidget,
      );
      expect(find.text('− R\$ 125,00'), findsOneWidget);
      expect(find.text(unlinkLabel), findsOneWidget);
      await unmountCard(tester);
    });

    testWidgets('Desfazer vínculo solta o par e devolve o manual', (
      tester,
    ) async {
      await mountCard(tester);

      await tester.tap(find.text(unlinkLabel));
      await settle(tester);

      expect(await pairedWith('online'), isEmpty);
      final stored = await imported('Uber *Trip');
      expect(stored.pairKind, isNull);
      expect(stored.reconciledWithId, isNull);
      await unmountCard(tester);
    });

    testWidgets('dois toques seguidos desfazem uma vez só', (tester) async {
      await mountCard(tester);

      await tester.tap(find.text(unlinkLabel));
      await tester.tap(find.text(unlinkLabel));
      await settle(tester);

      expect(spy.unlinks, 1);
      expect(find.text(unlinkFailed), findsNothing);
      await unmountCard(tester);
    });

    testWidgets('falha avisa em português claro e o botão volta', (
      tester,
    ) async {
      await mountCard(tester);
      await (db.update(
        db.transactions,
      )..where((t) => t.originalDescription.equals('Uber *Trip'))).write(
        const TransactionsCompanion(
          reconciledWithId: Value(null),
          pairKind: Value(null),
        ),
      );

      final logs = await capturingLogs(() async {
        await tester.tap(find.text(unlinkLabel));
        await settle(tester);
        await tester.tap(find.text(unlinkLabel));
        await settle(tester);
      });

      expect(tester.takeException(), isNull);
      expect(find.text(unlinkFailed), findsOneWidget);
      expect(find.textContaining('StateError'), findsNothing);
      expect(logs, hasLength(2));
      expect(logs.first, startsWith('Falha ao desfazer o vínculo: StateError'));
      expect(spy.unlinks, 2);
      await unmountCard(tester);
    });

    testWidgets('o botão é botão para o leitor de tela', (tester) async {
      final handle = tester.ensureSemantics();
      await mountCard(tester);

      expect(
        tester.getSemantics(find.widgetWithText(TextButton, unlinkLabel)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      handle.dispose();
      await unmountCard(tester);
    });

    testWidgets('modo discreto esconde valores e diferença', (tester) async {
      await SettingsRepository(
        db,
      ).update(const AppSettingsCompanion(discreetMode: Value(true)));
      await mountCard(tester);

      expect(find.textContaining('150,00'), findsNothing);
      expect(find.textContaining('25,00'), findsNothing);
      expect(find.textContaining('125,00'), findsNothing);
      expect(find.text('Lançado R\$ •••• em 10/10'), findsOneWidget);
      await unmountCard(tester);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('legível a 320 dp com a fonte a ${scale * 100}%', (
        tester,
      ) async {
        await mountCard(tester);
        tester.view.physicalSize = const Size(320 * 3, 915 * 3);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await settle(tester);

        expectOnOneLine(tester, find.text('Compra online'), word: 'online');
        final launched = find.textContaining('Lançado R\$ 150,00');
        expectOnOneLine(tester, launched, word: 'R\$ 150,00');
        final billed = find.textContaining('Fatura R\$ 25,00');
        expectOnOneLine(tester, billed, word: 'R\$ 25,00');
        expectOnOneLine(tester, billed, word: 'Uber');
        expectOnOneLine(tester, find.text('− R\$ 125,00'));
        await unmountCard(tester);
      });
    }
  });

  group('Desfazer vínculo com parcelas', () {
    late ProviderContainer container;
    late StagedPair pair;

    setUp(() async {
      db = openTestDatabase();
      cat = await CategoriesRepository(db).systemIds();
      card = await AccountsRepository(db).create(
        name: 'Nubank Cartão',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        now: DateTime.utc(2026, 1, 1),
      );
      await manual('online', 'Compra online', 15000, 10, installmentTotal: 10);
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => today),
        ],
      );
      final service = container.read(batchReconciliationServiceProvider);
      final started =
          await container
                  .read(receiveServiceProvider)
                  .start(
                    cardCsv([
                      '2026-10-01,Padaria Real,12.00',
                      '2026-10-28,Magalu,1500.00',
                    ]),
                  )
              as ReceiveStarted;
      await service.ensureReconciled(started.batchId);
      final importedId = (await TransactionsRepository(db).byBatch(
        started.batchId,
      )).singleWhere((r) => r.originalDescription == 'Magalu').id;
      await service.link(
        batchId: started.batchId,
        importedId: importedId,
        manualId: 'online',
      );
      pair = (await service.read(started.batchId)).linked.single;
    });

    testWidgets('o cartão mostra o aviso de parcelamento', (tester) async {
      await pumpApp(tester, db, today: today);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildTheme(Brightness.light),
            home: Scaffold(body: LinkedPairCard(pair: pair)),
          ),
        ),
      );
      await settle(tester);

      expect(
        find.text('Lançado parcelado em 10x, veio à vista'),
        findsOneWidget,
      );
      expect(find.text('mesmo valor'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      container.dispose();
      await unmountApp(tester);
    });
  });
}
