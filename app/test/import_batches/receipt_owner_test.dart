import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/application/batch_reading_service.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/import_batches/presentation/review_tile.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/shell/router.dart';
import 'package:vilanance/transactions/presentation/undo_snack_bar.dart';

import '../support/app_fonts.dart';
import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';

final today = DateTime.utc(2026, 11, 30, 12);

const confirmLabel = 'Confirmar e fechar período';
const nextInstallmentsNote =
    'Marcação salva. As próximas você muda no detalhe, depois de confirmar';

final simpleFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-08,Padaria Sao Jose,18.40',
]);

final firstInstallment = cardCsv(['2026-10-12,Loja Sofa - Parcela 1/3,100.00']);

final secondInstallment = cardCsv([
  '2026-11-12,Loja Sofa - Parcela 2/3,100.00',
], name: 'fatura-2.csv');

StatementFile incomeOfx() => StatementFile(
  'extrato.ofx',
  utf8.encode(
    'OFXHEADER:100\nDATA:OFXSGML\nVERSION:102\n\n'
    '<OFX><BANKMSGSRSV1><STMTTRNRS><STMTRS>\n'
    '<BANKACCTFROM>\n<BANKID>0260\n<ACCTID>9\n'
    '<ACCTTYPE>CHECKING\n</BANKACCTFROM>\n'
    '<BANKTRANLIST>\n<STMTTRN>\n<TRNTYPE>CREDIT\n<DTPOSTED>20261006\n'
    '<TRNAMT>50.00\n<FITID>in-1\n<NAME>Pix recebido\n</STMTTRN>\n'
    '</BANKTRANLIST>\n</STMTRS></STMTTRNRS></BANKMSGSRSV1></OFX>\n',
  ),
);

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late PeopleRepository people;
  late Map<SystemCategory, String> cat;
  late String ana;
  late FakeStatementFileSource files;

  setUp(() async {
    db = openTestDatabase();
    people = PeopleRepository(db);
    cat = await CategoriesRepository(db).systemIds();
    await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    ana = await people.create(name: 'Ana', now: DateTime.utc(2026, 1, 1));
    await people.create(name: 'Bia', now: DateTime.utc(2026, 1, 2));
    files = FakeStatementFileSource();
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> receive(WidgetTester tester, StatementFile file) async {
    files.nextPick = file;
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
    await tap(tester, find.text('Escolher arquivo'));
  }

  Future<void> reach(WidgetTester tester, StatementFile file) async {
    await pumpApp(tester, db, today: today, files: files);
    await receive(tester, file);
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

  Future<void> openDetails(WidgetTester tester) async {
    await see(tester, find.textContaining('Ver '));
    await tap(tester, find.textContaining('Ver '));
  }

  Finder tile(String description) =>
      find.widgetWithText(ReviewTile, description);

  Finder chip(String description, [String tooltip = 'De quem é']) =>
      find.descendant(of: tile(description), matching: find.byTooltip(tooltip));

  Finder chipText(String description, String text) =>
      find.descendant(of: tile(description), matching: find.text(text));

  Finder inSheet(String text) =>
      find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

  Future<void> choose(
    WidgetTester tester,
    String description,
    String name, {
    String tooltip = 'De quem é',
  }) async {
    await see(tester, chip(description, tooltip));
    await tap(tester, chip(description, tooltip));
    await tap(tester, inSheet(name));
  }

  Future<void> makeInvestment(WidgetTester tester, String description) async {
    await tap(
      tester,
      find.descendant(
        of: tile(description),
        matching: find.byType(ActionChip).first,
      ),
    );
    await tester.scrollUntilVisible(
      inSheet('Investimento'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(tester, inSheet('Investimento'));
    await tap(tester, find.text('Aplicar'));
  }

  Future<void> answerScope(WidgetTester tester, String option) async {
    await tap(tester, find.text(option));
    await tap(tester, find.text('Aplicar'));
  }

  Future<void> confirm(WidgetTester tester) async {
    await tap(tester, find.text(confirmLabel));
  }

  Future<TransactionRow> imported(String original) => (db.select(
    db.transactions,
  )..where((t) => t.originalDescription.equals(original))).getSingle();

  Future<Map<String, int>> sharesOf(String original) async =>
      sharesByPerson(db, (await imported(original)).id);

  testWidgets('R19.1 T05 dois toques marcam o novo, nas duas camadas', (
    tester,
  ) async {
    await reach(tester, simpleFile);

    await choose(tester, 'Padaria Sao Jose', 'Ana');

    expect(await sharesOf('Padaria Sao Jose'), {ana: -1840});
    expect(chipText('Padaria Sao Jose', 'De Ana'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Marcação salva'), findsOneWidget);

    await tap(tester, find.text('Desfazer'));
    expect(await sharesOf('Padaria Sao Jose'), isEmpty);
    expect(chipText('Padaria Sao Jose', 'Sua'), findsOneWidget);

    await openDetails(tester);
    await choose(tester, 'iFood', 'Ana');
    expect(await sharesOf('Ifd*Ifood'), {ana: -4590});
    expect(chipText('iFood', 'De Ana'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R15.6 T05 mudar para Investimento com pessoa diz o motivo', (
    tester,
  ) async {
    await reach(tester, simpleFile);
    await choose(tester, 'Padaria Sao Jose', 'Ana');
    final before = (await imported('Padaria Sao Jose')).categoryId;

    await makeInvestment(tester, 'Padaria Sao Jose');

    expect(
      find.textContaining('Tire a pessoa antes de mudar para Investimento.'),
      findsOneWidget,
    );
    expect((await imported('Padaria Sao Jose')).categoryId, before);
    expect(await sharesOf('Padaria Sao Jose'), {ana: -1840});
    await unmountApp(tester);
  });

  testWidgets('R15.6 T05 investimento não oferece "De quem é"', (tester) async {
    await reach(tester, simpleFile);

    await makeInvestment(tester, 'Padaria Sao Jose');
    await openDetails(tester);
    await see(tester, tile('Padaria Sao Jose'));

    expect(chipText('Padaria Sao Jose', 'Investimento'), findsOneWidget);
    expect(chip('Padaria Sao Jose'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.1 T05 o aviso com "Desfazer" não cobre o Confirmar', (
    tester,
  ) async {
    await reach(tester, simpleFile);
    await choose(tester, 'Padaria Sao Jose', 'Ana');

    expect(find.text('Desfazer').hitTestable(), findsOneWidget);
    expect(find.text(confirmLabel).hitTestable(), findsOneWidget);

    await tap(tester, find.text('Desfazer'));
    expect(await sharesOf('Padaria Sao Jose'), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R19.2 T05 teto e "em gastos" caem na hora; o total da fatura '
      'segue no valor cheio', (tester) async {
    await db
        .into(db.budgets)
        .insert(
          BudgetsCompanion.insert(
            id: 'b1',
            categoryId: cat[SystemCategory.restaurants]!,
            kind: BudgetKind.fixedAmount,
            amountCents: const Value(4000),
            validFrom: YearMonth(2026, 1),
          ),
        );
    await reach(tester, simpleFile);
    final batch = await db.select(db.importBatches).getSingle();
    await ProviderScope.containerOf(
      tester.element(find.byType(VilananceApp)),
    ).read(batchReadingServiceProvider).setPrintedTotal(batch.id, 6430);
    await settle(tester);
    expect(find.text('R\$ 64,30 em gastos'), findsOneWidget);
    expect(find.text('Impacto nos tetos'), findsOneWidget);
    expect(find.textContaining('Total da fatura com diferença'), findsNothing);

    await openDetails(tester);
    await choose(tester, 'iFood', 'Ana');
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(0);
    await settle(tester);

    expect(find.text('R\$ 18,40 em gastos'), findsOneWidget);
    expect(find.text('Impacto nos tetos'), findsNothing);
    expect(find.textContaining('Total da fatura com diferença'), findsNothing);
    await see(tester, find.text('Detalhes da leitura'));
    expect(find.textContaining('diferença'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.5 T05 "Esta e as próximas" vale depois de confirmar e a '
      'parcela que herda aparece marcada e se desmarca', (tester) async {
    await reach(tester, firstInstallment);
    await openDetails(tester);

    await choose(tester, 'Loja Sofa', 'Ana');
    expect(find.text('Parcela 1 de 3'), findsOneWidget);
    await answerScope(tester, 'Esta e as próximas');
    await confirm(tester);
    expect(await sharesOf('Loja Sofa - Parcela 1/3'), {ana: -10000});

    await receive(tester, secondInstallment);
    await openDetails(tester);
    await see(tester, chip('Loja Sofa'));
    expect(chipText('Loja Sofa', 'De Ana'), findsOneWidget);
    expect(await sharesOf('Loja Sofa - Parcela 2/3'), isEmpty);

    await choose(tester, 'Loja Sofa', 'Minha');

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(nextInstallmentsNote), findsOneWidget);
    expect(chipText('Loja Sofa', 'Sua'), findsOneWidget);
    expect((await imported('Loja Sofa - Parcela 2/3')).sharesOneOff, isTrue);

    await confirm(tester);
    expect(await sharesOf('Loja Sofa - Parcela 2/3'), isEmpty);
    expect(await owedNow(db), {ana: 10000});
    await unmountApp(tester);
  });

  testWidgets('R19.5 T05 escolher o que já se vê não grava e a herança chega '
      'ao confirmar', (tester) async {
    await reach(tester, firstInstallment);
    await openDetails(tester);
    await choose(tester, 'Loja Sofa', 'Ana');
    await answerScope(tester, 'Esta e as próximas');
    await confirm(tester);

    await receive(tester, secondInstallment);
    await openDetails(tester);
    await choose(tester, 'Loja Sofa', 'Ana');

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Desfazer'), findsNothing);
    expect(await sharesOf('Loja Sofa - Parcela 2/3'), isEmpty);
    expect((await imported('Loja Sofa - Parcela 2/3')).sharesOneOff, isFalse);

    await confirm(tester);
    expect(await sharesOf('Loja Sofa - Parcela 2/3'), {ana: -10000});
    await unmountApp(tester);
  });

  testWidgets('R19.5 T05 "Só esta" não passa para a parcela seguinte', (
    tester,
  ) async {
    await reach(tester, firstInstallment);
    await openDetails(tester);
    await choose(tester, 'Loja Sofa', 'Ana');
    await answerScope(tester, 'Só esta');
    await confirm(tester);
    expect(await sharesOf('Loja Sofa - Parcela 1/3'), {ana: -10000});

    await receive(tester, secondInstallment);
    await openDetails(tester);
    await see(tester, chip('Loja Sofa'));

    expect(chipText('Loja Sofa', 'Sua'), findsOneWidget);
    await confirm(tester);
    expect(await sharesOf('Loja Sofa - Parcela 2/3'), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R19.5 T05 o chip que sai da tela com o teclado aberto não '
      'perde a escolha', (tester) async {
    await reach(
      tester,
      cardCsv([
        for (var day = 10; day < 22; day++) '2026-09-$day,Qzx $day,10.00',
        '2026-10-12,Wvk Trp - Parcela 1/3,100.00',
      ]),
    );
    await see(tester, chip('Wvk Trp'));
    await tap(tester, chip('Wvk Trp'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 700 * 3);
    await settle(tester);
    expect(find.textContaining('Wvk Trp', skipOffstage: false), findsNothing);

    await tap(tester, inSheet('Ana'));
    tester.view.resetViewInsets();
    await settle(tester);
    await answerScope(tester, 'Só esta');

    expect(await sharesOf('Wvk Trp - Parcela 1/3'), {ana: -10000});
    await unmountApp(tester);
  });

  testWidgets('R19.4 T05 a entrada se liga a uma pessoa', (tester) async {
    await AccountsRepository(db).create(
      name: 'Conta Nubank',
      institution: Institution.nubank,
      kind: AccountKind.checking,
      now: DateTime.utc(2026),
    );
    await reach(tester, incomeOfx());
    await see(tester, chip('Pix Recebido', 'De quem veio'));
    expect(chipText('Pix Recebido', 'De ninguém'), findsOneWidget);

    await choose(tester, 'Pix Recebido', 'Ana', tooltip: 'De quem veio');

    expect(await sharesOf('Pix recebido'), {ana: 5000});
    expect(chipText('Pix Recebido', 'De Ana'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets(
    'R19.7 T05 o estorno do mesmo lote abre com as partes propostas',
    (tester) async {
      await reach(
        tester,
        cardCsv([
          '2026-10-08,Padaria Sao Jose,40.00',
          '2026-10-09,Padaria Sao Jose,-20.00',
        ]),
      );
      final purchase = (await db.select(db.transactions).get()).singleWhere(
        (t) => t.amountCents == -4000,
      );
      await people.replaceShares(purchase.id, [PersonShare(ana, -1000)]);
      await openDetails(tester);
      final refundChip = find.descendant(
        of: find.widgetWithText(ReviewTile, r'+R$ 20,00'),
        matching: find.byTooltip('De quem é'),
      );
      await see(tester, refundChip);

      await tap(tester, refundChip);
      expect(inSheet('Dividir a compra'), findsOneWidget);
      await tap(tester, inSheet('Concluir'));

      final refund = (await db.select(db.transactions).get()).singleWhere(
        (t) => t.amountCents == 2000,
      );
      expect(await sharesByPerson(db, refund.id), {ana: 500});
      await unmountApp(tester);
    },
  );

  testWidgets('R19.3 T05 descartar o recebimento não deixa dívida', (
    tester,
  ) async {
    await reach(tester, simpleFile);
    await choose(tester, 'Padaria Sao Jose', 'Ana');

    await tap(tester, find.byTooltip('Mais opções'));
    await tap(tester, find.text('Descartar recebimento'));
    await tap(tester, find.widgetWithText(FilledButton, 'Descartar'));

    expect(await db.select(db.transactionShares).get(), isEmpty);
    expect((await owedNow(db))[ana] ?? 0, 0);
    await unmountApp(tester);
  });

  testWidgets('R19.3 T05 pagamento de fatura e transferência própria não têm '
      'chip', (tester) async {
    await reach(
      tester,
      cardCsv([
        '2026-10-08,Padaria Sao Jose,18.40',
        '2026-10-10,Pagamento recebido,-100.00',
        '2026-10-11,Mercado Azul,30.00',
      ]),
    );
    await (db.update(db.transactions)
          ..where((t) => t.originalDescription.equals('Mercado Azul')))
        .write(const TransactionsCompanion(ownTransfer: Value(true)));
    await settle(tester);
    await openDetails(tester);
    tester.view.physicalSize = const Size(412 * 3, 3000 * 3);
    await settle(tester);

    expect(find.byType(ReviewTile), findsNWidgets(3));
    expect(find.byTooltip('De quem é'), findsOneWidget);
    expect(chip('Padaria Sao Jose'), findsOneWidget);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('R19.1 T05 categoria e pessoa se leem em 320 dp a '
        '${scale * 100}%', (tester) async {
      await reach(tester, simpleFile);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320 * 3, 900 * 3);
      await settle(tester);
      await see(tester, chip('Padaria Sao Jose'));
      await choose(tester, 'Padaria Sao Jose', 'Ana');
      await see(tester, chip('Padaria Sao Jose'));

      final category = chipText('Padaria Sao Jose', 'Sem categoria');
      final owner = chipText('Padaria Sao Jose', 'De Ana');
      expectWholeWords(tester, category, 'Sem categoria');
      expectWholeWords(tester, owner, 'De Ana');
      if (scale == 1.0) {
        expect(tester.getCenter(owner).dy, tester.getCenter(category).dy);
        expect(
          tester.getTopLeft(owner).dx,
          greaterThan(tester.getTopRight(category).dx),
        );
      }

      await tester.pump(undoSnackBarDuration);
      await settle(tester);
      await openDetails(tester);
      await see(tester, chip('iFood'));
      expectWholeWords(
        tester,
        chipText('iFood', 'Restaurantes e Delivery'),
        'Restaurantes e Delivery',
      );
      await people.create(name: 'Maria Fernanda', now: today);
      await choose(tester, 'iFood', 'Maria Fernanda');
      await see(tester, chip('iFood'));
      expectWholeWords(
        tester,
        chipText('iFood', 'De Maria Fernanda'),
        'De Maria Fernanda',
      );
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }
}
