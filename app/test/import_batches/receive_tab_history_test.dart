import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart' show ListTile, TextButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/application/batch_history_service.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/import_batches/presentation/history_screen.dart';
import 'package:vilanance/l10n/dates.dart';

import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late String card;

  setUp(() async {
    db = openTestDatabase();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 1),
    );
  });

  /// Lote confirmado de 26/09 a 25/10: um importado unido a um manual e um
  /// importado novo.
  Future<void> confirmedBatch() async {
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
            readCount: const Value(2),
            createdAt: DateTime.utc(2026, 10, 18),
            confirmedAt: Value(DateTime.utc(2026, 10, 18)),
          ),
        );
    TransactionsCompanion tx(
      String id, {
      required TransactionOrigin origin,
      String? batchId,
      String? pairedWith,
      ReconciliationStatus? status,
    }) => TransactionsCompanion.insert(
      id: id,
      accountId: card,
      batchId: Value(batchId),
      origin: origin,
      purchaseDate: DateTime.utc(2026, 10, 4),
      competence: YearMonth(2026, 10),
      cleanDescription: 'Cinema',
      amountCents: -3750,
      type: TransactionType.purchase,
      recordStatus: RecordStatus.confirmed,
      reconciliationStatus: Value(status),
      reconciledWithId: Value(pairedWith),
      createdAt: DateTime.utc(2026, 10, 4),
    );
    await db.batch(
      (b) => b.insertAll(db.transactions, [
        tx(
          'manual',
          origin: TransactionOrigin.manual,
          pairedWith: 'imp1',
          status: ReconciliationStatus.reconciled,
        ),
        tx(
          'imp1',
          origin: TransactionOrigin.imported,
          batchId: 'lote',
          pairedWith: 'manual',
        ),
        tx('imp2', origin: TransactionOrigin.imported, batchId: 'lote'),
      ]),
    );
  }

  Future<void> openReceiveTab(
    WidgetTester tester, {
    StatementFile? pick,
  }) async {
    await pumpApp(
      tester,
      db,
      files: FakeStatementFileSource()..nextPick = pick,
    );
    await tester.tap(find.text('Receber').last);
    await settle(tester);
  }

  group('Aba Receber', () {
    testWidgets('sem lote: escolher arquivo, cobertura e atalho do histórico', (
      tester,
    ) async {
      await openReceiveTab(tester);
      expect(find.text('Receber arquivo'), findsOneWidget);
      expect(find.text('Nubank Cartão'), findsOneWidget);
      expect(find.text('Nada recebido ainda'), findsOneWidget);
      expect(find.text('Histórico de recebimentos'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R12.1 mostra até quando cada conta foi recebida', (
      tester,
    ) async {
      await confirmedBatch();
      await openReceiveTab(tester);
      expect(find.text('Recebido até 25/10'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('escolher arquivo abre o resultado do recebimento', (
      tester,
    ) async {
      await openReceiveTab(
        tester,
        pick: cardCsv(['2026-10-04,Cinemark,37.50']),
      );
      await tester.tap(find.text('Escolher arquivo'));
      await settle(tester);
      expect(find.text('Confirmar e fechar período'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R4.2 Receber numa conta chega com ela escolhida', (
      tester,
    ) async {
      final second = await AccountsRepository(db).create(
        name: 'Nubank Cartão 2',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
        now: DateTime.utc(2026, 1, 1),
      );
      await openReceiveTab(
        tester,
        pick: cardCsv(['2026-10-04,Cinemark,37.50']),
      );
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Nubank Cartão 2'),
          matching: find.widgetWithText(TextButton, 'Receber'),
        ),
      );
      await settle(tester);
      expect(find.text('Confirmar e fechar período'), findsOneWidget);
      final batch = await db.select(db.importBatches).getSingle();
      expect(batch.accountId, second);
      await tester.tap(find.byTooltip('Sair'));
      await settle(tester);
      expect(find.text('Continuar recebimento'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R4.7 com lote pendente, as contas não oferecem Receber', (
      tester,
    ) async {
      await db
          .into(db.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              id: 'pendente',
              accountId: Value(card),
              fileName: 'fatura.csv',
              fileHash: 'p',
              format: 'nubankCardCsv',
              status: BatchStatus.staging,
              createdAt: DateTime.utc(2026, 10, 18),
            ),
          );
      await openReceiveTab(tester);
      expect(find.text('Nubank Cartão'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Receber'), findsNothing);
      await unmountApp(tester);
    });
  });

  group('T11 Histórico', () {
    testWidgets('lista o lote com status e contagens', (tester) async {
      await confirmedBatch();
      await openReceiveTab(tester);
      await tester.tap(find.text('Histórico de recebimentos'));
      await settle(tester);
      expect(find.text('fatura-outubro.csv'), findsOneWidget);
      expect(find.text('Confirmado'), findsOneWidget);
      expect(find.text('1 novos · 1 unidos · 0 ignorados'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R11.11 desfazer explica e devolve o manual', (tester) async {
      await confirmedBatch();
      await openReceiveTab(tester);
      await tester.tap(find.text('Histórico de recebimentos'));
      await settle(tester);
      await tester.tap(find.text('Desfazer recebimento'));
      await settle(tester);
      expect(
        find.text(
          '2 lançamentos importados serão apagados; seu lançamento manual '
          'que tinha sido unido voltará a aguardar fatura.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Desfazer'));
      await settle(tester);
      expect(find.text('Desfeito'), findsOneWidget);
      final manual = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals('manual'))).getSingle();
      expect(manual.reconciliationStatus, ReconciliationStatus.awaiting);
      await unmountApp(tester);
    });
  });

  test('T11 texto do desfazer', () {
    expect(
      undoText(const UndoPreview(importedCount: 87, restoredCount: 12)),
      '87 lançamentos importados serão apagados; seus 12 lançamentos '
      'manuais que tinham sido unidos voltarão a aguardar fatura.',
    );
    expect(
      undoText(const UndoPreview(importedCount: 1, restoredCount: 0)),
      '1 lançamento importado será apagado.',
    );
  });
}
