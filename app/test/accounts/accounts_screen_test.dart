import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';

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

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, db);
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
