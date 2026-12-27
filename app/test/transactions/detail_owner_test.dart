import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/application/people_service.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/presentation/detail/detail_screen.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';

void main() {
  Override heldSuggestion(Future<void> gate) =>
      peopleServiceProvider.overrideWith(
        (ref) => _HeldSuggestion(
          gate,
          people: ref.watch(peopleRepositoryProvider),
          transactions: ref.watch(transactionsRepositoryProvider),
          clock: ref.watch(clockProvider),
        ),
      );

  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late PeopleRepository people;
  late String card;
  late String ana;
  late String bia;

  setUp(() async {
    db = openTestDatabase();
    people = PeopleRepository(db);
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    ana = await people.create(name: 'Ana', now: DateTime.utc(2026, 1, 1));
    bia = await people.create(name: 'Bia', now: DateTime.utc(2026, 1, 2));
  });

  Future<void> insert(
    String id, {
    int cents = -10000,
    String description = 'Padaria Sol',
    TransactionType type = TransactionType.purchase,
    DateTime? date,
    RecordStatus status = RecordStatus.confirmed,
    ReconciliationStatus reconciliation = ReconciliationStatus.none,
    String? group,
    int? number,
    int? total,
    bool ownTransfer = false,
  }) async {
    final when = date ?? DateTime.utc(2026, 10, 12);
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: id,
            accountId: card,
            origin: TransactionOrigin.manual,
            purchaseDate: when,
            competence: YearMonth.of(when),
            cleanDescription: description,
            amountCents: cents,
            type: type,
            recordStatus: status,
            reconciliationStatus: Value(reconciliation),
            installmentGroupId: Value(group),
            installmentNumber: Value(number),
            installmentTotal: Value(total),
            ownTransfer: Value(ownTransfer),
            createdAt: testToday,
          ),
        );
  }

  Future<void> insertPlan({required int total, required int rows}) async {
    await db
        .into(db.installmentGroups)
        .insert(
          InstallmentGroupsCompanion.insert(
            id: 'g',
            accountId: card,
            cleanDescription: 'Sofá',
            totalInstallments: total,
            installmentAmountCents: -10000,
            purchaseDate: DateTime.utc(2026, 10, 12),
          ),
        );
    for (var n = 1; n <= rows; n++) {
      await insert(
        'p$n',
        description: n == 1 ? 'Sofá' : 'Sofá $n',
        date: DateTime.utc(2026, 9 + n, 12),
        group: 'g',
        number: n,
        total: total,
      );
    }
  }

  Future<TransactionRow> rowById(String id) =>
      (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle();

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> openDetail(
    WidgetTester tester, [
    String description = 'Padaria Sol',
  ]) async {
    await pumpApp(tester, db);
    await tap(tester, find.text('Extrato').last);
    await tap(tester, find.text(description));
  }

  Future<void> pushDetail(
    WidgetTester tester,
    String id, {
    List<Override> overrides = const [],
  }) async {
    await pumpApp(tester, db, overrides: overrides);
    final context = tester.element(find.byType(Scaffold).first);
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => DetailScreen(id: id)));
    await settle(tester);
  }

  Finder ownerRow([String label = 'De quem é']) => find.text(label);

  Finder inSheet(String text) =>
      find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

  Future<void> choose(
    WidgetTester tester,
    String name, {
    String label = 'De quem é',
  }) async {
    await tap(tester, ownerRow(label));
    await tap(tester, inSheet(name));
  }

  Future<void> answerScope(WidgetTester tester, String option) async {
    await tap(tester, find.text(option));
    await tap(tester, find.text('Aplicar'));
  }

  Future<void> undo(WidgetTester tester) => tap(tester, find.text('Desfazer'));

  testWidgets('R19.1 a linha fica logo abaixo do valor, como "Sua"', (
    tester,
  ) async {
    await insert('m');
    await openDetail(tester);

    expect(ownerRow(), findsOneWidget);
    expect(find.text('Sua'), findsOneWidget);
    expect(
      tester.getTopLeft(ownerRow()).dy,
      lessThan(tester.getTopLeft(find.text('Editável'.toUpperCase())).dy),
    );
    await unmountApp(tester);
  });

  testWidgets('R19.1 marcar grava as partes e "Desfazer" devolve', (
    tester,
  ) async {
    await insert('m');
    await openDetail(tester);

    await choose(tester, 'Ana');

    expect(await sharesByPerson(db, 'm'), {ana: -10000});
    expect((await rowById('m')).othersCents, -10000);
    expect(find.text('De Ana'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);

    await undo(tester);

    expect(await sharesByPerson(db, 'm'), isEmpty);
    expect((await rowById('m')).othersCents, 0);
    expect(find.text('Sua'), findsOneWidget);
    await unmountApp(tester);
  });

  Future<void> categorize(String id, String categoryId) =>
      (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(categoryId: Value(categoryId)),
      );

  Future<void> pickInvestment(WidgetTester tester) async {
    final list = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      inSheet('Investimento'),
      200,
      scrollable: list.first,
    );
    await tap(tester, inSheet('Investimento'));
  }

  testWidgets('R15.6 aporte não oferece "De quem é"', (tester) async {
    await insert('m');
    await categorize('m', investmentCategoryId);
    await openDetail(tester);

    expect(find.text('Investimento'), findsOneWidget);
    expect(ownerRow(), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R15.6 resgate não oferece "De quem veio"', (tester) async {
    await insert('m', cents: 10000, type: TransactionType.income);
    await categorize('m', investmentWithdrawalCategoryId);
    await openDetail(tester);

    expect(find.text('Resgate de investimento'), findsOneWidget);
    expect(ownerRow('De quem veio'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R15.6 mudar para Investimento com pessoa diz o motivo e não '
      'altera nada', (tester) async {
    await insert('m');
    await people.replaceShares('m', [PersonShare(ana, -10000)]);
    await openDetail(tester);

    await tap(tester, find.text('Categoria'));
    await pickInvestment(tester);

    expect(
      find.text('Tire a pessoa antes de mudar para Investimento.'),
      findsOneWidget,
    );
    expect((await rowById('m')).categoryId, isNull);
    expect(await sharesByPerson(db, 'm'), {ana: -10000});
    await unmountApp(tester);
  });

  testWidgets('R15.6 R7.2 "Todos" com uma pessoa em outro lançamento diz o '
      'motivo', (tester) async {
    await insert('m', date: DateTime.utc(2026, 10, 13));
    await insert('n');
    await people.replaceShares('n', [PersonShare(ana, -10000)]);
    await pushDetail(tester, 'm');

    await tap(tester, find.text('Categoria'));
    await pickInvestment(tester);
    await tap(tester, find.text('Todos'));
    await tap(tester, find.text('Aplicar'));

    expect(
      find.text(
        'Algum dos lançamentos tem pessoa. '
        'Tire a pessoa antes de mudar para Investimento.',
      ),
      findsOneWidget,
    );
    expect((await rowById('m')).categoryId, isNull);
    expect((await rowById('n')).categoryId, isNull);
    await unmountApp(tester);
  });

  testWidgets('R15.6 trocar em massa no Extrato diz o motivo e mantém a '
      'seleção', (tester) async {
    await insert('m');
    await insert('n', description: 'Cinema Sol');
    await people.replaceShares('n', [PersonShare(ana, -10000)]);
    await pumpApp(tester, db);
    await tap(tester, find.text('Extrato').last);
    await tester.longPress(find.text('Padaria Sol'));
    await settle(tester);
    await tap(tester, find.text('Cinema Sol'));

    await tap(tester, find.byTooltip('Trocar categoria'));
    await pickInvestment(tester);

    expect(
      find.text(
        'Algum dos lançamentos tem pessoa. '
        'Tire a pessoa antes de mudar para Investimento.',
      ),
      findsOneWidget,
    );
    expect(find.text('2 selecionados'), findsOneWidget);
    expect((await rowById('m')).categoryId, isNull);
    expect((await rowById('n')).categoryId, isNull);
    await unmountApp(tester);
  });

  testWidgets('R19.5 a 1/10 sozinha pergunta o alcance; "Só esta" marca', (
    tester,
  ) async {
    await insert('m', number: 1, total: 10);
    await openDetail(tester);

    await choose(tester, 'Ana');
    expect(find.text('Parcela 1 de 10'), findsOneWidget);
    await answerScope(tester, 'Só esta');

    expect(await sharesByPerson(db, 'm'), {ana: -10000});
    expect((await rowById('m')).sharesOneOff, isTrue);
    await unmountApp(tester);
  });

  testWidgets('R19.5 "Esta e as próximas" alcança as seguintes e desfaz tudo', (
    tester,
  ) async {
    await insertPlan(total: 3, rows: 3);
    await people.replaceShares('p2', [PersonShare(bia, -10000)]);
    await (db.update(db.transactions)..where((t) => t.id.equals('p2'))).write(
      const TransactionsCompanion(sharesOneOff: Value(true)),
    );
    await openDetail(tester, 'Sofá');

    await choose(tester, 'Ana');
    await answerScope(tester, 'Esta e as próximas');

    expect(await sharesByPerson(db, 'p1'), {ana: -10000});
    expect(await sharesByPerson(db, 'p2'), {ana: -10000});
    expect(await sharesByPerson(db, 'p3'), {ana: -10000});
    expect((await rowById('p2')).sharesOneOff, isFalse);

    await undo(tester);

    expect(await sharesByPerson(db, 'p1'), isEmpty);
    expect(await sharesByPerson(db, 'p2'), {bia: -10000});
    expect(await sharesByPerson(db, 'p3'), isEmpty);
    expect((await rowById('p1')).sharesOneOff, isFalse);
    expect((await rowById('p2')).sharesOneOff, isTrue);
    await unmountApp(tester);
  });

  testWidgets('R19.5 cancelar o alcance não grava nada', (tester) async {
    await insert('m', number: 1, total: 10);
    await openDetail(tester);

    await choose(tester, 'Ana');
    await tap(tester, find.text('Cancelar'));

    expect(await sharesByPerson(db, 'm'), isEmpty);
    expect((await rowById('m')).sharesOneOff, isFalse);
    expect(find.text('Desfazer'), findsNothing);

    await choose(tester, 'Ana');
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(await sharesByPerson(db, 'm'), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R19.5 a última parcela não pergunta', (tester) async {
    await insert('m', number: 10, total: 10);
    await openDetail(tester);

    await choose(tester, 'Ana');

    expect(find.byType(AlertDialog), findsNothing);
    expect(await sharesByPerson(db, 'm'), {ana: -10000});
    await unmountApp(tester);
  });

  testWidgets('R19.5 desmarcar parcela confirmada pergunta o alcance', (
    tester,
  ) async {
    await insert('m', number: 1, total: 10);
    await people.replaceShares('m', [PersonShare(ana, -10000)]);
    await openDetail(tester);

    await choose(tester, 'Minha');
    await answerScope(tester, 'Só esta');

    expect(await sharesByPerson(db, 'm'), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R19.5 desmarcar parcela em conferência não pergunta', (
    tester,
  ) async {
    await insert('m', number: 1, total: 10, status: RecordStatus.staging);
    await people.replaceShares('m', [PersonShare(ana, -10000)]);
    await pushDetail(tester, 'm');

    await choose(tester, 'Minha');

    expect(find.byType(AlertDialog), findsNothing);
    expect(await sharesByPerson(db, 'm'), isEmpty);
    expect((await rowById('m')).sharesOneOff, isTrue);
    await unmountApp(tester);
  });

  testWidgets('R19.5 concluir igual não grava nem pergunta', (tester) async {
    await insert('m', number: 1, total: 10);
    await openDetail(tester);

    await choose(tester, 'Minha');

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Desfazer'), findsNothing);
    expect((await rowById('m')).sharesOneOff, isFalse);
    await unmountApp(tester);
  });

  testWidgets('R19.1 escolher a mesma pessoa não regrava', (tester) async {
    await insert('m', number: 1, total: 10);
    await people.replaceShares('m', [PersonShare(ana, -10000)]);
    await openDetail(tester);

    await choose(tester, 'Ana');

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Desfazer'), findsNothing);
    expect((await rowById('m')).sharesOneOff, isFalse);
    await unmountApp(tester);
  });

  testWidgets('R19.1 valor pequeno demais não se diz dividido', (tester) async {
    await insert('m', cents: -1);
    await openDetail(tester);

    await tap(tester, ownerRow());
    await tap(tester, inSheet('Dividir'));
    await tap(tester, inSheet('Ana'));

    expect(find.text('O valor é pequeno demais para dividir.'), findsOneWidget);
    await tap(tester, find.text('Concluir'));
    expect(await sharesByPerson(db, 'm'), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R19.4 entrada se liga, troca, desfaz e se desliga', (
    tester,
  ) async {
    await insert(
      'e',
      cents: 5000,
      description: 'Pix recebido',
      type: TransactionType.income,
    );
    await openDetail(tester, 'Pix recebido');

    expect(ownerRow('De quem veio'), findsOneWidget);
    expect(find.text('De ninguém'), findsOneWidget);

    await choose(tester, 'Ana', label: 'De quem veio');
    expect(await sharesByPerson(db, 'e'), {ana: 5000});
    expect(find.text('De Ana'), findsOneWidget);

    await choose(tester, 'Bia', label: 'De quem veio');
    expect(await sharesByPerson(db, 'e'), {bia: 5000});
    await undo(tester);
    expect(await sharesByPerson(db, 'e'), {ana: 5000});

    await choose(tester, 'De ninguém', label: 'De quem veio');
    expect(await sharesByPerson(db, 'e'), isEmpty);
    await undo(tester);
    expect(await sharesByPerson(db, 'e'), {ana: 5000});
    await unmountApp(tester);
  });

  testWidgets('R19.4 o primeiro vínculo se desfaz para ninguém', (
    tester,
  ) async {
    await insert(
      'e',
      cents: 5000,
      description: 'Ted recebida',
      type: TransactionType.transferIn,
    );
    await openDetail(tester, 'Ted recebida');

    await choose(tester, 'Ana', label: 'De quem veio');
    await undo(tester);

    expect(await sharesByPerson(db, 'e'), isEmpty);
    expect((await rowById('e')).othersCents, 0);
    await unmountApp(tester);
  });

  testWidgets('R19.4 entrada com cara de parcela não pergunta o alcance', (
    tester,
  ) async {
    await insert(
      'e',
      cents: 5000,
      description: 'Reembolso',
      type: TransactionType.income,
      number: 1,
      total: 3,
    );
    await openDetail(tester, 'Reembolso');

    await choose(tester, 'Ana', label: 'De quem veio');

    expect(find.byType(AlertDialog), findsNothing);
    expect(await sharesByPerson(db, 'e'), {ana: 5000});
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('R19.5 o diálogo de parcela se lê em 320 dp a '
        '${scale * 100}%', (tester) async {
      await insert('m', number: 1, total: 10);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pushDetail(tester, 'm');
      tester.view.physicalSize = const Size(320 * 3, 800 * 3);
      await settle(tester);
      await choose(tester, 'Ana');

      for (final text in [
        'Vale para quais parcelas?',
        'Parcela 1 de 10',
        'Só esta',
        'As outras ficam como estão.',
        'Esta e as próximas',
        'As parcelas seguintes ficam iguais a esta.',
        'Cancelar',
        'Aplicar',
      ]) {
        await tester.ensureVisible(find.text(text));
        await tester.pump();
        expectWholeWords(tester, find.text(text), text);
      }
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }

  Future<void> insertRefund() async {
    await insert('c', cents: -10000, date: DateTime.utc(2026, 10, 5));
    await people.replaceShares('c', [PersonShare(ana, -4000)]);
    await insert(
      'r',
      cents: 5000,
      type: TransactionType.refund,
      date: DateTime.utc(2026, 10, 14),
    );
  }

  testWidgets('R19.7 estorno abre com as partes propostas e as grava', (
    tester,
  ) async {
    await insertRefund();
    await pushDetail(tester, 'r');

    expect(ownerRow(), findsOneWidget);
    expect(find.text('Sua'), findsOneWidget);

    await tap(tester, ownerRow());
    expect(inSheet('Dividir a compra'), findsOneWidget);
    await tap(tester, find.text('Concluir'));

    expect(await sharesByPerson(db, 'r'), {ana: 2000});
    expect(find.text('Abate R\$ 20,00 de Ana'), findsOneWidget);
    await undo(tester);
    expect(await sharesByPerson(db, 'r'), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R19.7 dois toques seguidos abrem uma folha só', (tester) async {
    final gate = Completer<void>();
    await insertRefund();
    await pushDetail(tester, 'r', overrides: [heldSuggestion(gate.future)]);

    await tester.tap(ownerRow());
    await tester.pump();
    await tester.tap(ownerRow());
    await tester.pump();
    gate.complete();
    await settle(tester);

    expect(find.byType(BottomSheet), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.7 sair antes da proposta não abre a folha', (tester) async {
    final gate = Completer<void>();
    await insertRefund();
    await pushDetail(tester, 'r', overrides: [heldSuggestion(gate.future)]);
    final navigator = Navigator.of(tester.element(ownerRow()));

    await tester.tap(ownerRow());
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Text('outra tela')),
      ),
    );
    await tester.pump();
    gate.complete();
    await settle(tester);

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('outra tela'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.3 transferência própria não oferece a linha', (
    tester,
  ) async {
    await insert('m', ownTransfer: true);
    await openDetail(tester);

    expect(find.text('Transferência entre contas'), findsOneWidget);
    expect(ownerRow(), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.3 pagamento de fatura não oferece a linha', (tester) async {
    await insert('m', type: TransactionType.billPayment);
    await pushDetail(tester, 'm');

    expect(find.text('Transferência entre contas'), findsOneWidget);
    expect(ownerRow(), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R11.6 manual conciliado não oferece a linha', (tester) async {
    await insert('m', reconciliation: ReconciliationStatus.reconciled);
    await pushDetail(tester, 'm');

    expect(find.text('Transferência entre contas'), findsOneWidget);
    expect(ownerRow(), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.1 falha ao gravar avisa e não muda nada', (tester) async {
    await insert('m', number: 1, total: 10);
    await db.customStatement(
      'CREATE TRIGGER fail_shares BEFORE INSERT ON transaction_shares '
      "BEGIN SELECT RAISE(ABORT, 'falha'); END",
    );
    await openDetail(tester);

    await choose(tester, 'Ana');
    await answerScope(tester, 'Só esta');

    expect(find.text('Não consegui salvar.'), findsOneWidget);
    expect(find.text('Desfazer'), findsNothing);
    expect(await sharesByPerson(db, 'm'), isEmpty);
    expect((await rowById('m')).othersCents, 0);
    expect((await rowById('m')).sharesOneOff, isFalse);
    await unmountApp(tester);
  });

  testWidgets('R2.2 transferência com partes avisa e "Desfazer" religa', (
    tester,
  ) async {
    await insert('m', number: 1, total: 10);
    await people.replaceShares('m', [PersonShare(ana, -4000)]);
    await (db.update(db.transactions)..where((t) => t.id.equals('m'))).write(
      const TransactionsCompanion(sharesOneOff: Value(true)),
    );
    await openDetail(tester);

    await tap(tester, find.byType(SwitchListTile));

    expect(await sharesByPerson(db, 'm'), isEmpty);
    expect(ownerRow(), findsNothing);
    await undo(tester);

    expect((await rowById('m')).ownTransfer, isFalse);
    expect(await sharesByPerson(db, 'm'), {ana: -4000});
    expect((await rowById('m')).othersCents, -4000);
    expect((await rowById('m')).sharesOneOff, isTrue);
    expect(find.text('Ana deve R\$ 40,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R2.2 transferência sem partes não avisa', (tester) async {
    await insert('m');
    await openDetail(tester);

    await tap(tester, find.byType(SwitchListTile));

    expect((await rowById('m')).ownTransfer, isTrue);
    expect(find.text('Desfazer'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.1 a linha é botão para o leitor de tela', (tester) async {
    final semantics = tester.ensureSemantics();
    await insert('m');
    await openDetail(tester);

    expect(
      tester.getSemantics(ownerRow()),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto esconde o valor da parte', (tester) async {
    await insert('m');
    await people.replaceShares('m', [PersonShare(ana, -4000)]);
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await pushDetail(tester, 'm');

    expect(find.textContaining('Ana deve'), findsOneWidget);
    expect(find.textContaining('40,00'), findsNothing);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('R19.1 a linha se lê em 320 dp a ${scale * 100}%', (
      tester,
    ) async {
      await insert('m');
      await people.replaceShares('m', [PersonShare(ana, -4000)]);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pushDetail(tester, 'm');
      tester.view.physicalSize = const Size(320 * 3, 800 * 3);
      await settle(tester);

      await tester.ensureVisible(ownerRow());
      await settle(tester);
      expectWholeWords(tester, find.text('De quem é'), 'De quem é');
      expectWholeWords(
        tester,
        find.text('Ana deve R\$ 40,00'),
        'Ana deve R\$ 40,00',
      );
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }
}

class _HeldSuggestion extends PeopleService {
  _HeldSuggestion(
    this.gate, {
    required super.people,
    required super.transactions,
    required super.clock,
  });

  final Future<void> gate;

  @override
  Future<List<PersonShare>> suggestRefundShares(String transactionId) async {
    final shares = await super.suggestRefundShares(transactionId);
    await gate;
    return shares;
  }
}
