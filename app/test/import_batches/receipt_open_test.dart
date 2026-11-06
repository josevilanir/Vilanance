import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/shell/router.dart';

import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

final octoberFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-12,PAG*BARDOZE,88.00',
]);

const confirmLabel = 'Confirmar e fechar período';

void main() {
  setUpAll(initDateFormats);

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

  Future<void> openDetails(WidgetTester tester) async {
    await tester.tap(find.text('Detalhes da leitura'));
    await settle(tester);
  }

  Future<ImportBatchRow> batch() => db.select(db.importBatches).getSingle();

  testWidgets('R4.1 escolher o arquivo mostra o resultado, já conciliado', (
    tester,
  ) async {
    await card();
    await openReceipt(tester);
    expect(find.text('Receber arquivo'), findsOneWidget);

    await pickFile(tester);
    expect(find.text('3 lidos · 3 novos'), findsOneWidget);
    expect(
      find.text('Nenhum lançamento seu para conferir neste período.'),
      findsOneWidget,
    );
    expect(find.text(confirmLabel), findsOneWidget);
    expect((await batch()).reconciledAt, isNotNull);
    await unmountApp(tester);
  });

  testWidgets('R4.5 detalhes da leitura: conta, período e linhas lidas', (
    tester,
  ) async {
    await card();
    await openReceipt(tester);
    await pickFile(tester);
    expect(find.text('fatura.csv'), findsOneWidget);

    await openDetails(tester);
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
    expect(
      find.text('3 lidos · 1 unido aos seus lançamentos · 2 novos'),
      findsOneWidget,
    );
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
    await tester.tap(find.text('Trocar'));
    await settle(tester);
    await tester.tap(find.text('BB Cartão'));
    await settle(tester);

    final b = await batch();
    expect(b.accountId, other);
    expect(b.reconciledAt, isNotNull);
    expect(find.text(confirmLabel), findsOneWidget);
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
