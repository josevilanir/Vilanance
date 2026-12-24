import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/import_batches/presentation/receipt_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/shell/router.dart';

import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

class _HeldFileSource extends FakeStatementFileSource {
  final answer = Completer<StatementFile?>();
  var picks = 0;

  @override
  Future<StatementFile?> pick() {
    picks++;
    return answer.future;
  }
}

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
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
  });

  /// Fatura de setembro recebida: lote confirmado até 25/09, duas compras e o
  /// pagamento da fatura anterior (que não entra no total lido).
  Future<void> receiveSeptember({int? printed}) async {
    await db
        .into(db.statements)
        .insert(
          StatementsCompanion.insert(
            id: 'fatura-set',
            accountId: card,
            referenceMonth: YearMonth(2026, 9),
            printedTotalCents: Value(printed),
          ),
        );
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'lote',
            accountId: Value(card),
            statementId: const Value('fatura-set'),
            fileName: 'set.csv',
            fileHash: 'h',
            format: 'nubankCardCsv',
            status: BatchStatus.confirmed,
            periodStart: Value(DateTime.utc(2026, 8, 26)),
            periodEnd: Value(DateTime.utc(2026, 9, 25)),
            createdAt: DateTime.utc(2026, 9, 26),
          ),
        );
    for (final (id, cents, type) in [
      ('a', -10000, TransactionType.purchase),
      ('b', -3750, TransactionType.purchase),
      ('c', 50000, TransactionType.billPayment),
    ]) {
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: id,
              accountId: card,
              statementId: const Value('fatura-set'),
              batchId: const Value('lote'),
              origin: TransactionOrigin.imported,
              purchaseDate: DateTime.utc(2026, 9, 10),
              competence: YearMonth(2026, 9),
              cleanDescription: id,
              amountCents: cents,
              type: type,
              recordStatus: RecordStatus.confirmed,
              createdAt: DateTime.utc(2026, 9, 26),
            ),
          );
    }
  }

  Future<void> open(WidgetTester tester, {StatementFile? pick}) async {
    await pumpApp(
      tester,
      db,
      files: FakeStatementFileSource()..nextPick = pick,
    );
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.tap(find.text('Contas'));
    await settle(tester);
  }

  testWidgets('T08 lista com tipo, sem a cobertura; Carteira é do sistema', (
    tester,
  ) async {
    await receiveSeptember();
    await open(tester);
    expect(find.text('Cartão de crédito'), findsOneWidget);
    expect(find.textContaining('recebido até'), findsNothing);
    expect(find.text('Dinheiro · sem conferência'), findsOneWidget);
    expect(find.text('Sistema'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T08 criar conta corrente', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Nova conta'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('conta-nome')), 'BB Corrente');
    await tester.tap(find.text('Banco do Brasil'));
    await tester.tap(find.text('Conta corrente'));
    await settle(tester);
    expect(find.byKey(const Key('conta-fechamento')), findsNothing);
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(find.text('BB Corrente'), findsOneWidget);
    expect(find.text('Conta corrente'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T08 cartão sem os dias não salva', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Nova conta'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('conta-nome')), 'BB Cartão');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(
      find.text('Cartão precisa dos dias de fechamento e vencimento (1 a 31)'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('T08 detalhe do cartão: total lido × impresso', (tester) async {
    await receiveSeptember(printed: 13750);
    await open(tester);
    await tester.tap(find.text('Nubank Cartão'));
    await settle(tester);
    expect(find.text('Nubank · fecha dia 25 · vence dia 2'), findsOneWidget);
    expect(find.text('Setembro 2026'), findsOneWidget);
    expect(find.text(r'Lido R$ 137,50 · impresso R$ 137,50'), findsOneWidget);
    expect(find.text('Confere'), findsOneWidget);
    await unmountApp(tester);
  });

  final importButton = find.widgetWithText(FilledButton, 'Importar extrato');
  final resume = find.text('Continuar recebimento');

  Future<void> openAccount(
    WidgetTester tester,
    String name, {
    StatementFile? pick,
  }) async {
    await open(tester, pick: pick);
    await tester.tap(find.text(name));
    await settle(tester);
  }

  testWidgets('R4.2 "Importar extrato" chega com a conta sugerida', (
    tester,
  ) async {
    final second = await AccountsRepository(db).create(
      name: 'Nubank Cartão 2',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 2),
    );
    await openAccount(
      tester,
      'Nubank Cartão 2',
      pick: cardCsv(['2026-10-04,Cinemark,37.50']),
    );
    expect(tester.getSize(importButton).height, greaterThanOrEqualTo(44));
    await tester.tap(importButton);
    await settle(tester);
    expect(find.text('Confirmar e fechar período'), findsOneWidget);
    final batch = await db.select(db.importBatches).getSingle();
    expect(batch.accountId, second);

    await tester.tap(find.byTooltip('Sair'));
    await settle(tester);
    expect(resume, findsOneWidget);
    expect(importButton, findsNothing);
    await unmountApp(tester);
  });

  testWidgets(
    '"Importar extrato" espera o fluxo antes de aceitar outro toque',
    (tester) async {
      final files = _HeldFileSource();
      await pumpApp(tester, db, files: files);
      await tester.tap(find.text('Ajustes').last);
      await settle(tester);
      await tester.tap(find.text('Contas'));
      await settle(tester);
      await tester.tap(find.text('Nubank Cartão'));
      await settle(tester);

      await tester.tap(importButton);
      await tester.tap(importButton);
      await settle(tester);
      expect(files.picks, 1);
      expect(tester.widget<FilledButton>(importButton).enabled, isFalse);

      files.answer.complete(null);
      await settle(tester);
      expect(tester.widget<FilledButton>(importButton).enabled, isTrue);
      await unmountApp(tester);
    },
  );

  testWidgets('R4.4 descartar volta ao detalhe da conta', (tester) async {
    await openAccount(
      tester,
      'Nubank Cartão',
      pick: cardCsv(['2026-10-04,Cinemark,37.50']),
    );
    await tester.tap(importButton);
    await settle(tester);
    await tester.tap(find.byTooltip('Mais opções'));
    await settle(tester);
    await tester.tap(find.text('Descartar recebimento'));
    await settle(tester);
    await tester.tap(find.text('Descartar'));
    await settle(tester);
    expect(find.byType(ReceiptScreen, skipOffstage: false), findsNothing);
    expect(find.widgetWithText(AppBar, 'Nubank Cartão'), findsOneWidget);
    expect(importButton, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R4.7 com lote pendente, o detalhe só continua o recebimento', (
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
            periodStart: Value(DateTime.utc(2026, 10, 1)),
            periodEnd: Value(DateTime.utc(2026, 10, 12)),
            createdAt: DateTime.utc(2026, 10, 18),
          ),
        );
    await openAccount(tester, 'Nubank Cartão');
    expect(importButton, findsNothing);
    await tester.tap(resume);
    await settle(tester);
    expect(find.byType(ReceiptScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Sair'));
    await settle(tester);
    expect(resume, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T08 a Carteira não importa extrato', (tester) async {
    final wallet = (await AccountsRepository(
      db,
    ).active()).singleWhere((a) => a.kind == AccountKind.wallet);
    await pumpApp(tester, db);
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.account(wallet.id)),
    );
    await settle(tester);
    expect(find.widgetWithText(AppBar, wallet.name), findsOneWidget);
    expect(importButton, findsNothing);
    expect(resume, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T08 editar e arquivar', (tester) async {
    await open(tester);
    await tester.tap(find.text('Nubank Cartão'));
    await settle(tester);
    await tester.tap(find.byTooltip('Editar'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('conta-nome')), 'Roxinho');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(find.text('Roxinho'), findsOneWidget);

    await tester.tap(find.byTooltip('Arquivar'));
    await settle(tester);
    await tester.tap(find.text('Arquivar').last);
    await settle(tester);
    expect(find.text('Contas'), findsOneWidget);
    expect(find.text('Roxinho'), findsNothing);
    await unmountApp(tester);
  });
}
