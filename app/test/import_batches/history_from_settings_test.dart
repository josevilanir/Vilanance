import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart' show TextButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/application/batch_history_service.dart';
import 'package:vilanance/import_batches/presentation/history_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/shell/router.dart';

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

  Future<void> openReceipt(WidgetTester tester) async {
    await pumpApp(tester, db);
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
  }

  Future<void> openHistory(WidgetTester tester) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.tap(find.text('Histórico de recebimentos'));
    await settle(tester);
  }

  group('T05 cobertura', () {
    testWidgets('R12.1 mostra até quando cada conta foi recebida', (
      tester,
    ) async {
      await confirmedBatch();
      await openReceipt(tester);
      expect(find.text('Recebido até 25/10'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R4.7 com lote pendente, não oferece Receber nem outro '
        'arquivo', (tester) async {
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
              periodStart: Value(DateTime.utc(2026, 9, 26)),
              periodEnd: Value(DateTime.utc(2026, 10, 18)),
              createdAt: DateTime.utc(2026, 10, 18),
            ),
          );
      await openReceipt(tester);
      expect(find.text('Confirmar e fechar período'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Receber'), findsNothing);
      expect(find.text('Escolher arquivo'), findsNothing);
      await unmountApp(tester);
    });
  });

  group('T11 Histórico', () {
    testWidgets('lista o lote com status e contagens', (tester) async {
      await confirmedBatch();
      await openHistory(tester);
      expect(find.text('fatura-outubro.csv'), findsOneWidget);
      expect(find.text('Confirmado'), findsOneWidget);
      expect(find.text('1 novos · 1 unidos · 0 ignorados'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R11.11 desfazer explica e devolve o manual', (tester) async {
      await confirmedBatch();
      await openHistory(tester);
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
