import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/shell/router.dart';

import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 30, 12);

/// F01/F02/F03/F05: fatura de 26/09 a 20/10.
final octoberFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-12,PAG*BARDOZE,88.00',
  '2026-10-20,Uber *Trip,25.00',
]);

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late String card;

  Future<void> manual(String id, String name, int cents, int day) async {
    final cat = await CategoriesRepository(db).systemIds();
    await db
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
            createdAt: DateTime.utc(2026, 10, day),
          ),
        );
  }

  setUp(() async {
    db = openTestDatabase();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 1),
    );
    await manual('cinema', 'Cinema', 3750, 4);
    await manual('bar', 'Bar do Zé', 8000, 12);
    await manual('online', 'Compra online', 15000, 10);
    await manual('tenis', 'Tênis', 30000, 28);
  });

  /// Abre o wizard, recebe a fatura e avança até a Etapa 3.
  Future<void> reachReconcile(WidgetTester tester) async {
    await pumpApp(
      tester,
      db,
      today: today,
      files: FakeStatementFileSource()..nextPick = octoberFile,
    );
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
    await tester.tap(find.text('Escolher arquivo'));
    await settle(tester);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
  }

  /// Rola a etapa até [text] ficar inteiro na tela: tocar num item cortado
  /// acerta o rodapé "Continuar".
  Future<void> see(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(text));
    await settle(tester);
  }

  Future<TransactionRow?> row(String id) => (db.select(
    db.transactions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<TransactionRow> importedPairedWith(String manualId) => (db.select(
    db.transactions,
  )..where((t) => t.reconciledWithId.equals(manualId))).getSingle();

  testWidgets('R11 as quatro seções na ordem da spec', (tester) async {
    await reachReconcile(tester);
    // Título da etapa e rótulo do indicador de progresso.
    expect(find.text('Conciliar'), findsNWidgets(2));
    expect(
      find.text('1 lançamento depois de 20/10 aguarda a próxima fatura'),
      findsOneWidget,
    );
    expect(find.text('Precisam de confirmação'), findsOneWidget);
    expect(find.text(r'+ R$ 8,00'), findsOneWidget);
    await see(tester, 'Não encontrados na fatura');
    await see(tester, 'Compra online');
    await see(tester, 'Não lançados');
    await see(
      tester,
      'Você não tinha lançado este gasto de Restaurantes e Delivery',
    );
    await see(tester, 'Unidos automaticamente');
    await see(tester, '1 lançamento encontrado com mesma data e valor');
    await unmountApp(tester);
  });

  testWidgets('R11.3 "São gastos diferentes" grava e sobrevive a voltar', (
    tester,
  ) async {
    await reachReconcile(tester);
    await tester.tap(find.text('São gastos diferentes'));
    await settle(tester);
    expect((await importedPairedWith('bar')).pairDeclined, isTrue);

    await tester.tap(find.byTooltip('Voltar'));
    await settle(tester);
    expect(find.text('Leitura concluída'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    expect((await importedPairedWith('bar')).pairDeclined, isTrue);
    final segmented = tester.widget<SegmentedButton<bool>>(
      find.byType(SegmentedButton<bool>),
    );
    expect(segmented.selected, {true});
    await unmountApp(tester);
  });

  testWidgets('F05 "Excluir" apaga o manual não encontrado', (tester) async {
    await reachReconcile(tester);
    await see(tester, 'Excluir');
    await tester.tap(find.text('Excluir'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await settle(tester);
    expect(await row('online'), isNull);
    expect(find.text('Não encontrados na fatura'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R11.8 "Mudar conta" tira o manual da conciliação', (
    tester,
  ) async {
    final other = await AccountsRepository(db).create(
      name: 'BB Cartão',
      institution: Institution.bancoDoBrasil,
      kind: AccountKind.creditCard,
    );
    await reachReconcile(tester);
    await see(tester, 'Mudar conta');
    await tester.tap(find.text('Mudar conta'));
    await settle(tester);
    await tester.tap(find.text('BB Cartão'));
    await settle(tester);
    expect((await row('online'))!.accountId, other);
    expect(find.text('Compra online'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('"Manter" só confirma: nada muda no banco', (tester) async {
    await reachReconcile(tester);
    await see(tester, 'Manter');
    await tester.tap(find.text('Manter'));
    await settle(tester);
    expect(find.text('Mantido: continua contando'), findsOneWidget);
    expect(
      (await row('online'))!.reconciliationStatus,
      ReconciliationStatus.awaiting,
    );
    await unmountApp(tester);
  });

  testWidgets('R11.10 "Separar" um par automático', (tester) async {
    await reachReconcile(tester);
    await see(tester, '1 lançamento encontrado com mesma data e valor');
    await tester.tap(
      find.text('1 lançamento encontrado com mesma data e valor'),
    );
    await settle(tester);
    await see(tester, 'Separar');
    await tester.tap(find.text('Separar'));
    await settle(tester);
    expect((await importedPairedWith('cinema')).pairDeclined, isTrue);
    await unmountApp(tester);
  });

  testWidgets('"Continuar" vai para a Etapa 4', (tester) async {
    await reachReconcile(tester);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    expect((await db.select(db.importBatches).getSingle()).wizardStep, 4);
    await unmountApp(tester);
  });
}
