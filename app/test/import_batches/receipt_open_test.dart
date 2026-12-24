import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/application/batch_reading_service.dart';
import 'package:vilanance/import_batches/application/coverage_providers.dart';
import 'package:vilanance/import_batches/presentation/receipt_screen.dart';
import 'package:vilanance/import_batches/presentation/receipt_summary_card.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/shell/router.dart';

import '../support/app_fonts.dart';
import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

final octoberFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-12,PAG*BARDOZE,88.00',
]);

final calmFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-09-27,Ifd*Ifood,30.00',
]);

const confirmLabel = 'Confirmar e fechar período';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late FakeStatementFileSource files;

  setUp(() {
    db = openTestDatabase();
    files = FakeStatementFileSource()..nextPick = octoberFile;
  });

  Future<String> card() => AccountsRepository(db).create(
    name: 'Nubank Cartão',
    institution: Institution.nubank,
    kind: AccountKind.creditCard,
    now: DateTime.utc(2026, 1, 1),
  );

  Future<void> openReceipt(WidgetTester tester) async {
    await pumpApp(tester, db, files: files);
    // O push só completa quando a rota sai; o teste segue com ela aberta.
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
  }

  Future<void> pickFile(WidgetTester tester) async {
    await tester.tap(find.text('Escolher arquivo'));
    await settle(tester);
  }

  Future<void> see(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(finder);
    await settle(tester);
  }

  final detailsButton = find.textContaining('Ver todos os');

  Future<void> openDetails(WidgetTester tester) async {
    await see(tester, detailsButton);
    await tester.tap(detailsButton);
    await settle(tester);
  }

  Future<ImportBatchRow> batch() => db.select(db.importBatches).getSingle();

  Future<void> setPrintedTotal(WidgetTester tester, int? cents) async {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(VilananceApp)),
    );
    await container
        .read(batchReadingServiceProvider)
        .setPrintedTotal((await batch()).id, cents);
    await settle(tester);
  }

  testWidgets('R4.1 escolher o arquivo mostra o resultado, já conciliado', (
    tester,
  ) async {
    await card();
    await openReceipt(tester);
    expect(find.text('Receber arquivo'), findsOneWidget);

    await pickFile(tester);
    expect(find.text('3 lançamentos'), findsOneWidget);
    expect(find.text(r'R$ 171,40 em gastos'), findsOneWidget);
    expect(find.textContaining('aos seus'), findsNothing);
    expect(find.text('Ver todos os 3 lançamentos'), findsOneWidget);
    expect(find.text(confirmLabel), findsOneWidget);
    expect((await batch()).reconciledAt, isNotNull);
    await unmountApp(tester);
  });

  testWidgets('T05 sem pendência a tela é o card, o botão e o Confirmar', (
    tester,
  ) async {
    await card();
    files.nextPick = calmFile;
    await openReceipt(tester);
    await pickFile(tester);

    expect(find.byType(ReceiptSummaryCard), findsOneWidget);
    expect(find.text('Ver todos os 2 lançamentos'), findsOneWidget);
    expect(find.text(confirmLabel), findsOneWidget);
    expect(
      find.text('Nenhum lançamento seu para conferir neste período.'),
      findsNothing,
    );
    for (final hidden in [
      'Detalhes da leitura',
      'Esqueceu algo? Adicionar lançamento',
      'Depois de confirmar',
      'Novos sem pendência · 2',
      'Precisam de confirmação',
      'Novos para conferir',
    ]) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
    await unmountApp(tester);
  });

  testWidgets('T05 o botão abre tudo de uma vez e volta a recolher', (
    tester,
  ) async {
    await card();
    files.nextPick = calmFile;
    await openReceipt(tester);
    await pickFile(tester);

    await openDetails(tester);
    expect(find.text('Ocultar detalhes'), findsOneWidget);
    expect(find.textContaining('Ver todos os'), findsNothing);
    for (final shown in [
      'Novos sem pendência · 2',
      'Detalhes da leitura',
      'Esqueceu algo? Adicionar lançamento',
      'Depois de confirmar',
    ]) {
      await see(tester, find.text(shown));
      expect(find.text(shown), findsOneWidget, reason: shown);
    }

    await see(tester, find.text('Ocultar detalhes'));
    await tester.tap(find.text('Ocultar detalhes'));
    await settle(tester);
    expect(find.text('Ver todos os 2 lançamentos'), findsOneWidget);
    expect(find.text('Detalhes da leitura'), findsNothing);
    expect(find.text('Depois de confirmar'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T05 um lançamento só diz "Ver o lançamento"', (tester) async {
    await card();
    files.nextPick = cardCsv(['2026-10-04,Cinemark Iguatemi,37.50']);
    await openReceipt(tester);
    await pickFile(tester);
    expect(find.text('Ver o lançamento'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T05 o botão é botão, diz se está aberto e tem 48 dp', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await card();
    await openReceipt(tester);
    await pickFile(tester);

    final closed = find.ancestor(
      of: find.text('Ver todos os 3 lançamentos'),
      matching: find.byType(MergeSemantics),
    );
    expect(
      tester.getSemantics(closed.first),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: false,
      ),
    );
    expect(tester.getSize(closed.first).height, greaterThanOrEqualTo(48));

    await openDetails(tester);
    final open = find.ancestor(
      of: find.text('Ocultar detalhes'),
      matching: find.byType(MergeSemantics),
    );
    expect(
      tester.getSemantics(open.first),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: true,
      ),
    );
    handle.dispose();
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T05 o botão é legível em 320 dp a ${scale}x', (tester) async {
      await card();
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openReceipt(tester);
      await pickFile(tester);
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      await settle(tester);

      for (final label in ['Ver todos os 3 lançamentos', 'Ocultar detalhes']) {
        final text = find.text(label);
        await see(tester, text);
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
        final word = label.split(' ').last;
        final start = label.indexOf(word);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + word.length),
        );
        expect(boxes.map((b) => b.top.round()).toSet(), hasLength(1));
        expect(boxes.last.right, lessThanOrEqualTo(paragraph.size.width));
        expect(tester.takeException(), isNull);
        if (label != 'Ocultar detalhes') await openDetails(tester);
      }
      await unmountApp(tester);
    });
  }

  group('T05 total da fatura com diferença', () {
    const warning = 'Total da fatura com diferença de R\$ 28,60';

    testWidgets('o aviso fica fora dos detalhes e não se repete dentro', (
      tester,
    ) async {
      await card();
      await openReceipt(tester);
      await pickFile(tester);
      tester.view.physicalSize = const Size(400 * 3, 3000 * 3);
      await settle(tester);
      expect(
        find.textContaining('Total da fatura com diferença'),
        findsNothing,
      );

      await setPrintedTotal(tester, 20000);
      await see(tester, find.text(warning));
      expect(find.text(warning), findsOneWidget);
      expect(find.text('Conferência de total'), findsNothing);

      await openDetails(tester);
      await see(tester, find.text('Conferência de total'));
      expect(find.text('Diferença de R\$ 28,60'), findsOneWidget);
      await see(tester, find.text(warning));
      expect(find.text(warning), findsOneWidget);

      await setPrintedTotal(tester, 17140);
      expect(
        find.textContaining('Total da fatura com diferença'),
        findsNothing,
      );

      await setPrintedTotal(tester, 16000);
      expect(
        find.text('Total da fatura com diferença de R\$ 11,40'),
        findsOneWidget,
      );
      await setPrintedTotal(tester, 15000);
      expect(
        find.text('Total da fatura com diferença de R\$ 21,40'),
        findsOneWidget,
      );
      await unmountApp(tester);
    });

    testWidgets('R13.5 no modo discreto o aviso não mostra o valor', (
      tester,
    ) async {
      await card();
      await SettingsRepository(
        db,
      ).update(const AppSettingsCompanion(discreetMode: Value(true)));
      await openReceipt(tester);
      await pickFile(tester);
      await setPrintedTotal(tester, 20000);
      await see(tester, find.text('Total da fatura com diferença'));

      expect(find.text('Total da fatura com diferença'), findsOneWidget);
      expect(find.textContaining('28,60'), findsNothing);
      await unmountApp(tester);
    });
  });

  testWidgets('R4.5 detalhes da leitura: conta, período e linhas lidas', (
    tester,
  ) async {
    await card();
    await openReceipt(tester);
    await pickFile(tester);
    expect(find.text('fatura.csv'), findsNothing);

    await openDetails(tester);
    await see(tester, find.text('fatura.csv'));
    expect(find.text('fatura.csv'), findsOneWidget);
    expect(find.text('3 lidos, 0 ignorados'), findsOneWidget);
    expect(find.text('26/09 a 12/10/2026'), findsAtLeastNWidgets(1));
    expect(find.text('Nubank Cartão'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R11.2 um manual igual ao do arquivo aparece como unido', (
    tester,
  ) async {
    final account = await card();
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'cinema',
            accountId: account,
            origin: TransactionOrigin.manual,
            purchaseDate: DateTime.utc(2026, 10, 4),
            competence: YearMonth(2026, 10),
            cleanDescription: 'Cinema',
            amountCents: -3750,
            type: TransactionType.purchase,
            recordStatus: RecordStatus.confirmed,
            reconciliationStatus: const Value(ReconciliationStatus.awaiting),
            createdAt: testToday,
          ),
        );
    await openReceipt(tester);
    await pickFile(tester);
    expect(find.text('3 lançamentos'), findsOneWidget);
    expect(find.text('1 unido aos seus'), findsOneWidget);
    expect(find.text('Unidos automaticamente · 1'), findsNothing);
    await openDetails(tester);
    await see(tester, find.text('Unidos automaticamente · 1'));
    expect(find.text('Unidos automaticamente · 1'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('Conferência de total: informar o total impresso', (
    tester,
  ) async {
    await card();
    await openReceipt(tester);
    await pickFile(tester);
    await openDetails(tester);
    expect(
      find.text('Informe o total impresso para conferir.'),
      findsOneWidget,
    );

    await see(tester, find.text('Informar'));
    await tester.tap(find.text('Informar'));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('input-dialog-field')),
      '17140',
    );
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(find.text('✓ Confere'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R5.5 "Trocar" a conta refaz a conciliação sozinha', (
    tester,
  ) async {
    final first = await card();
    final other = await AccountsRepository(db).create(
      name: 'BB Cartão',
      institution: Institution.bancoDoBrasil,
      kind: AccountKind.creditCard,
    );
    await openReceipt(tester);
    await pickFile(tester);
    expect((await batch()).accountId, first);

    await openDetails(tester);
    await see(tester, find.text('Trocar'));
    await tester.tap(find.text('Trocar'));
    await settle(tester);
    await tester.tap(find.text('BB Cartão'));
    await settle(tester);

    final b = await batch();
    expect(b.accountId, other);
    expect(b.reconciledAt, isNotNull);
    expect(find.text(confirmLabel), findsOneWidget);
    await see(tester, find.text('Ocultar detalhes'));
    await unmountApp(tester);
  });

  testWidgets('R4.2 sem cartão: cria a conta a partir do arquivo', (
    tester,
  ) async {
    await openReceipt(tester);
    await pickFile(tester);
    expect(find.text('De qual cartão é esta fatura?'), findsOneWidget);

    await tester.tap(find.text('Criar conta “Nubank Cartão”'));
    await settle(tester);
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(find.text(confirmLabel), findsOneWidget);
    final created = (await AccountsRepository(
      db,
    ).active()).singleWhere((a) => a.kind == AccountKind.creditCard);
    expect(created.name, 'Nubank Cartão');
    await unmountApp(tester);
  });

  Finder receiveOf(String name) => find.descendant(
    of: find.widgetWithText(ListTile, name),
    matching: find.widgetWithText(TextButton, 'Receber'),
  );

  testWidgets('R4.2 sem lote, "Receber" numa conta chega com ela sugerida', (
    tester,
  ) async {
    await card();
    final second = await AccountsRepository(db).create(
      name: 'Nubank Cartão 2',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 2),
    );
    await openReceipt(tester);
    expect(find.text('Nada recebido ainda'), findsNWidgets(2));
    expect(find.text('Histórico de recebimentos'), findsNothing);

    await tester.tap(receiveOf('Nubank Cartão 2'));
    await settle(tester);
    expect(find.text(confirmLabel), findsOneWidget);
    expect((await batch()).accountId, second);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'sem lote rola inteiro em 320 dp a ${scale}x, acima do indicador',
      (tester) async {
        for (var i = 1; i <= 4; i++) {
          await AccountsRepository(db).create(
            name: 'Nubank Cartão $i',
            institution: Institution.nubank,
            kind: AccountKind.creditCard,
            now: DateTime.utc(2026, 1, i),
          );
        }
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, db, files: files, bottomInset: 34);
        unawaited(
          ProviderScope.containerOf(
            tester.element(find.byType(VilananceApp)),
          ).read(routerProvider).push(Routes.receipt),
        );
        await settle(tester);
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        await settle(tester);
        expect(tester.takeException(), isNull);

        final list = find.descendant(
          of: find.byType(ReceiptScreen),
          matching: find.byType(Scrollable),
        );
        final last = receiveOf('Nubank Cartão 4');
        await tester.scrollUntilVisible(last, 200, scrollable: list.first);
        final position = tester.state<ScrollableState>(list.first).position;
        position.jumpTo(position.maxScrollExtent);
        await settle(tester);

        final lastRow = find.widgetWithText(ListTile, 'Nubank Cartão 4');
        expect(tester.getRect(lastRow).bottom, lessThanOrEqualTo(640 - 34));
        expect(tester.getSize(last).height, greaterThanOrEqualTo(44));
        final name = tester.renderObject<RenderParagraph>(
          find.text('Nubank Cartão 4'),
        );
        expect(name.didExceedMaxLines, isFalse);
        expect(
          name.getBoxesForSelection(
            const TextSelection(baseOffset: 7, extentOffset: 13),
          ),
          hasLength(1),
        );
        expect(tester.takeException(), isNull);
        await unmountApp(tester);
      },
    );
  }

  Future<void> openWithCoverage(
    WidgetTester tester,
    Stream<List<AccountCoverage>> coverage,
  ) async {
    await pumpApp(
      tester,
      db,
      files: files,
      overrides: [accountCoverageProvider.overrideWith((ref) => coverage)],
    );
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
  }

  final noAccounts = find.textContaining('Nenhuma conta do banco ainda');
  final coverageFailed = find.text('Não consegui ler a cobertura das contas.');

  testWidgets(
    'R12.1 erro na cobertura avisa em vez de dizer que não há conta',
    (tester) async {
      await openWithCoverage(tester, Stream.error(StateError('sem banco')));
      expect(coverageFailed, findsOneWidget);
      expect(noAccounts, findsNothing);
      await unmountApp(tester);
    },
  );

  testWidgets('R12.1 carregando a cobertura não afirma que não há conta', (
    tester,
  ) async {
    final coverage = StreamController<List<AccountCoverage>>();
    await openWithCoverage(tester, coverage.stream);
    expect(noAccounts, findsNothing);
    expect(coverageFailed, findsNothing);

    coverage.add(const []);
    await settle(tester);
    expect(noAccounts, findsOneWidget);
    await unmountApp(tester);
    unawaited(coverage.close());
  });

  testWidgets('R5.1 arquivo já recebido avisa e não cria lote', (tester) async {
    final account = await card();
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'antigo',
            accountId: Value(account),
            fileName: 'fatura.csv',
            fileHash: _hashOf(octoberFile.bytes),
            format: 'nubankCardCsv',
            status: BatchStatus.confirmed,
            createdAt: DateTime.utc(2026, 10, 1),
            confirmedAt: Value(DateTime.utc(2026, 10, 2)),
          ),
        );
    await openReceipt(tester);
    await pickFile(tester);
    expect(find.text('Este arquivo já foi recebido em 02/10.'), findsOneWidget);
    expect(await db.select(db.importBatches).get(), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('F08 sair (X) mantém o lote e a faixa do Início reabre', (
    tester,
  ) async {
    await card();
    await openReceipt(tester);
    await pickFile(tester);
    await tester.tap(find.byTooltip('Sair'));
    await settle(tester);
    expect(find.text('Continuar recebimento'), findsOneWidget);
    expect((await batch()).status, BatchStatus.staging);

    await tester.tap(find.text('Continuar recebimento'));
    await settle(tester);
    expect(find.text(confirmLabel), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R4.4 "Descartar recebimento" apaga o lote', (tester) async {
    await card();
    await openReceipt(tester);
    await pickFile(tester);
    await tester.tap(find.byTooltip('Mais opções'));
    await settle(tester);
    await tester.tap(find.text('Descartar recebimento'));
    await settle(tester);
    await tester.tap(find.text('Descartar'));
    await settle(tester);
    expect((await batch()).status, BatchStatus.discarded);
    expect(await db.select(db.transactions).get(), isEmpty);
    await unmountApp(tester);
  });
}

String _hashOf(List<int> bytes) => parseStatement(bytes).fileHash;
