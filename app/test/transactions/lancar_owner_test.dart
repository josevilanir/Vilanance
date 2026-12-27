import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/application/people_providers.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/shell/router.dart';

import '../support/app_fonts.dart';
import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';
import '../support/type_amount.dart';

const _tooSmall = 'O valor é pequeno demais para dividir.';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String ana;
  late String bia;

  setUp(() async {
    db = openTestDatabase();
    final people = PeopleRepository(db);
    ana = await people.create(name: 'Ana', now: DateTime.utc(2026, 1, 1));
    bia = await people.create(name: 'Bia', now: DateTime.utc(2026, 1, 2));
  });

  final save = find.byKey(const Key('lancar-save'));
  final saveAndNew = find.byKey(const Key('lancar-save-and-new'));
  final lazer = find.byKey(const Key('category-Lazer'));
  final detailsPill = find.byKey(const Key('context-pill-details'));
  final field = find.byKey(const Key('lancar-owner'));

  Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await settle(tester);
  }

  Future<void> tapVisible(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await settle(tester);
    await tapAndSettle(tester, target);
  }

  Future<void> openSheet(WidgetTester tester) =>
      tapAndSettle(tester, find.byKey(const Key('bottom-bar-launch')));

  Future<void> start(WidgetTester tester) async {
    await pumpApp(tester, db);
    await openSheet(tester);
  }

  Future<void> openDetails(WidgetTester tester) =>
      tapAndSettle(tester, detailsPill);

  Future<void> pickInvestment(WidgetTester tester) async {
    await tapVisible(tester, find.byKey(const Key('category-more')));
    final option = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Investimento'),
    );
    await tester.scrollUntilVisible(
      option,
      200,
      scrollable: find
          .descendant(
            of: find.byType(BottomSheet).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapVisible(tester, option);
  }

  Future<void> closeDetails(WidgetTester tester) =>
      tapVisible(tester, find.text('Pronto'));

  Future<void> openOwner(WidgetTester tester) async {
    await openDetails(tester);
    await tapVisible(tester, field);
  }

  Future<void> markWhole(WidgetTester tester, String personId) async {
    await openOwner(tester);
    final back = find.text('Voltar');
    if (back.evaluate().isNotEmpty) await tapVisible(tester, back);
    await tapAndSettle(tester, find.byKey(ValueKey('owner-$personId')));
    await closeDetails(tester);
  }

  Future<void> markSplit(WidgetTester tester, List<String> ids) async {
    await openOwner(tester);
    await tapVisible(tester, find.text('Dividir'));
    for (final id in ids) {
      await tapVisible(tester, find.byKey(ValueKey('split-$id')));
    }
    await tapVisible(tester, find.text('Concluir'));
    await closeDetails(tester);
  }

  Future<void> pickInstallments(WidgetTester tester, String label) async {
    await openDetails(tester);
    await tapVisible(tester, find.text('À vista'));
    await tapAndSettle(tester, find.text(label).last);
    await closeDetails(tester);
  }

  Future<List<TransactionRow>> rows() async =>
      (await db.select(db.transactions).get())..sort(
        (a, b) =>
            (a.installmentNumber ?? 0).compareTo(b.installmentNumber ?? 0),
      );

  Future<List<Map<String, int>>> sharesOfRows() async => [
    for (final r in await rows()) await sharesByPerson(db, r.id),
  ];

  Future<void> addLeisureBudget() async {
    final leisure = (await CategoriesRepository(
      db,
    ).systemIds())[SystemCategory.leisure]!;
    await BudgetsRepository(db).insert(
      Budget(
        id: 'teto',
        categoryId: leisure,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
  }

  String fieldTexts(WidgetTester tester) => tester
      .widgetList<Text>(find.descendant(of: field, matching: find.byType(Text)))
      .map((t) => t.data)
      .join(' | ');

  for (final markFirst in [true, false]) {
    final moment = markFirst ? 'antes' : 'depois';
    testWidgets('R19.1 marcar $moment do valor grava as mesmas partes', (
      tester,
    ) async {
      await start(tester);
      if (!markFirst) await typeAmount(tester, '10000');
      await markSplit(tester, [ana, bia]);
      if (markFirst) await typeAmount(tester, '10000');
      await tapAndSettle(tester, lazer);
      await tapAndSettle(tester, save);

      expect((await rows()).single.othersCents, -6666);
      expect(await sharesOfRows(), [
        {ana: -3333, bia: -3333},
      ]);
      await unmountApp(tester);
    });
  }

  testWidgets('R9.7 parcelado divide por parcela e soma o total de cada um', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '10000');
    await tapAndSettle(tester, lazer);
    await markSplit(tester, [ana, bia]);
    await pickInstallments(tester, r'3x de R$ 33,33');
    await tapAndSettle(tester, save);

    final shares = await sharesOfRows();
    expect(shares, hasLength(3));
    for (final person in [ana, bia]) {
      expect(shares.fold<int>(0, (sum, s) => sum + s[person]!), -3333);
    }
    await unmountApp(tester);
  });

  testWidgets('R10.9 a prévia do teto usa só a parte da dona', (tester) async {
    await addLeisureBudget();
    await start(tester);
    await typeAmount(tester, '10000');
    await tapAndSettle(tester, lazer);
    await markSplit(tester, [ana]);

    expect(find.textContaining(r'→ R$ 50,00 de R$ 450,00'), findsOneWidget);

    await markWhole(tester, ana);
    expect(find.text(r'Lazer: R$ 0,00 de R$ 450,00 (0%)'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets(
    'R10.9 no parcelado a prévia é a 1ª parcela menos as partes dela, '
    'igual ao gravado',
    (tester) async {
      await addLeisureBudget();
      await start(tester);
      await typeAmount(tester, '10001');
      await tapAndSettle(tester, lazer);
      await markSplit(tester, [ana, bia]);
      await pickInstallments(tester, r'3x de R$ 33,33');

      final preview = tester.widget<Text>(find.textContaining('→')).data!;
      await tapAndSettle(tester, save);

      final first = (await rows()).first;
      final own = (first.amountCents - first.othersCents).abs();
      expect(own, 1113);
      expect(preview, contains('→ ${formatBrl(own)} de'));
      await unmountApp(tester);
    },
  );

  testWidgets('R15.6 com Investimento escolhido "De quem é" não aparece', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '5000');
    await pickInvestment(tester);
    await openDetails(tester);

    expect(field, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R15.6 trocar para Investimento tira a marcação feita', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '5000');
    await tapAndSettle(tester, lazer);
    await markWhole(tester, ana);

    await pickInvestment(tester);

    expect(find.bySemanticsLabel('Adicionar detalhes'), findsOneWidget);
    await tapAndSettle(tester, save);
    expect((await rows()).single.categoryId, investmentCategoryId);
    expect((await rows()).single.othersCents, 0);
    expect(await sharesOfRows(), [<String, int>{}]);
    await unmountApp(tester);
  });

  testWidgets('R15.6 voltar de Investimento traz a marcação de volta', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '5000');
    await tapAndSettle(tester, lazer);
    await markWhole(tester, ana);
    await pickInvestment(tester);

    await tapAndSettle(tester, lazer);

    expect(find.bySemanticsLabel('Detalhes preenchidos'), findsOneWidget);
    await tapAndSettle(tester, save);
    expect(await sharesOfRows(), [
      {ana: -5000},
    ]);
    await unmountApp(tester);
  });

  testWidgets('R15.6 R9.8 com pessoa marcada a descrição não sugere '
      'Investimento', (tester) async {
    await db
        .into(db.merchantRules)
        .insert(
          MerchantRulesCompanion.insert(
            id: 'r',
            pattern: 'reserva',
            matchType: RuleMatchType.contains,
            categoryId: const Value(investmentCategoryId),
            origin: RuleOrigin.user,
            createdAt: DateTime.utc(2026),
          ),
        );
    await start(tester);
    await typeAmount(tester, '5000');
    await markWhole(tester, ana);

    await openDetails(tester);
    await tester.enterText(
      find.byKey(const Key('lancar-description')),
      'Reserva',
    );
    await settle(tester);
    expect(field, findsOneWidget);
    await closeDetails(tester);
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, save);

    expect(await sharesOfRows(), [
      {ana: -5000},
    ]);
    await unmountApp(tester);
  });

  testWidgets('R19.3 passar por Entrada limpa a marcação', (tester) async {
    await start(tester);
    await typeAmount(tester, '5000');
    await markWhole(tester, ana);

    await tapAndSettle(tester, find.text('Entrada'));
    await openDetails(tester);
    expect(field, findsNothing);
    await closeDetails(tester);
    await tapAndSettle(tester, find.text('Gasto'));

    expect(find.bySemanticsLabel('Adicionar detalhes'), findsOneWidget);
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, save);
    expect(await sharesOfRows(), [<String, int>{}]);
    await unmountApp(tester);
  });

  testWidgets(
    'R19.3 transferência própria limpa a marcação e esconde o campo',
    (tester) async {
      await start(tester);
      await typeAmount(tester, '5000');
      await tapAndSettle(tester, lazer);
      await markWhole(tester, ana);
      await openDetails(tester);

      await tapVisible(tester, find.byType(Switch));
      expect(field, findsNothing);
      await tapVisible(tester, find.byType(Switch));
      expect(fieldTexts(tester), contains('Sua'));
      await closeDetails(tester);
      await tapAndSettle(tester, save);

      expect(await sharesOfRows(), [<String, int>{}]);
      await unmountApp(tester);
    },
  );

  testWidgets('T06 + detalhes mostra quem foi marcado e marca a pílula', (
    tester,
  ) async {
    await start(tester);
    await markWhole(tester, ana);

    expect(find.bySemanticsLabel('Detalhes preenchidos'), findsOneWidget);
    await openDetails(tester);
    expect(fieldTexts(tester), 'De quem é | De Ana');
    await unmountApp(tester);
  });

  testWidgets('R13.5 no modo discreto o campo não mostra o valor', (
    tester,
  ) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await start(tester);
    await typeAmount(tester, '10000');
    await markSplit(tester, [ana]);
    await openDetails(tester);

    expect(fieldTexts(tester), contains('Ana deve'));
    expect(fieldTexts(tester), isNot(contains('50,00')));
    await unmountApp(tester);
  });

  testWidgets('R19.1 "Salvar e outro" não repete a pessoa no próximo', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '5000');
    await tapAndSettle(tester, lazer);
    await markWhole(tester, ana);
    await tapAndSettle(tester, saveAndNew);

    expect(find.bySemanticsLabel('Adicionar detalhes'), findsOneWidget);
    await typeAmount(tester, '700');
    await tapAndSettle(tester, save);

    final shares = await sharesOfRows();
    expect(shares, hasLength(2));
    expect(shares.where((s) => s.isNotEmpty), [
      {ana: -5000},
    ]);
    await unmountApp(tester);
  });

  testWidgets('R19.1 lançar sem marcar não muda os toques nem lê pessoas', (
    tester,
  ) async {
    var reads = 0;
    await pumpApp(
      tester,
      db,
      overrides: [
        allPeopleProvider.overrideWith((ref) {
          reads++;
          return Stream.value(const []);
        }),
      ],
    );
    await openSheet(tester);
    await typeAmount(tester, '3700');
    await tapAndSettle(tester, lazer);
    await tapAndSettle(tester, save);

    expect(find.byType(BottomSheet), findsNothing);
    expect(await sharesOfRows(), [<String, int>{}]);
    expect(reads, 0);
    await unmountApp(tester);
  });

  testWidgets('R19.1 valor que não dá para dividir avisa e não grava calado', (
    tester,
  ) async {
    await start(tester);
    await markSplit(tester, [ana]);
    await typeAmount(tester, '1');
    await tapAndSettle(tester, lazer);
    expect(find.text(_tooSmall), findsNothing);

    for (final button in [save, saveAndNew]) {
      await tapAndSettle(tester, button);

      expect(find.text(_tooSmall), findsOneWidget);
      expect(await rows(), isEmpty);
    }
    await openDetails(tester);
    expect(fieldTexts(tester), 'De quem é | $_tooSmall');
    await closeDetails(tester);

    await typeAmount(tester, '100');
    await settle(tester);
    expect(find.text(_tooSmall), findsNothing);
    await tapAndSettle(tester, save);
    expect(await sharesOfRows(), [
      {ana: -50},
    ]);
    await unmountApp(tester);
  });

  testWidgets('R19.3 salvar como Entrada depois de marcar não leva a pessoa', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '3700');
    await markWhole(tester, ana);
    await tapAndSettle(tester, find.text('Entrada'));
    await tapAndSettle(tester, find.byKey(const Key('category-Salário')));
    await tapAndSettle(tester, save);

    expect((await rows()).single.amountCents, 3700);
    expect(await sharesOfRows(), [<String, int>{}]);
    await unmountApp(tester);
  });

  testWidgets('R19.3 salvar como transferência própria não leva a pessoa', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '3700');
    await tapAndSettle(tester, lazer);
    await markWhole(tester, ana);
    await openDetails(tester);
    await tapVisible(tester, find.text('Transferência entre minhas contas'));
    await closeDetails(tester);
    await tapAndSettle(tester, save);

    expect((await rows()).single.ownTransfer, isTrue);
    expect(await sharesOfRows(), [<String, int>{}]);
    await unmountApp(tester);
  });

  Future<void> markCustom(
    WidgetTester tester,
    Map<String, String> typed,
  ) async {
    await openOwner(tester);
    await tapVisible(tester, find.text('Dividir'));
    for (final MapEntry(:key, :value) in typed.entries) {
      await tapVisible(tester, find.byKey(ValueKey('split-$key')));
      final input = find.descendant(
        of: find.byKey(ValueKey('share-$key')),
        matching: find.byType(TextField),
      );
      await tester.enterText(input, value);
      await settle(tester);
    }
    await tapVisible(tester, find.text('Concluir'));
    await closeDetails(tester);
  }

  testWidgets('R19.1 partes desiguais seguem a proporção se o valor muda', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '1000');
    await tapAndSettle(tester, lazer);
    await markCustom(tester, {ana: '300', bia: '100'});
    await tapAndSettle(tester, find.byKey(const Key('amount-key-0')));
    await tapAndSettle(tester, save);

    expect((await rows()).single.amountCents, -10000);
    expect(await sharesOfRows(), [
      {ana: -3000, bia: -1000},
    ]);
    await unmountApp(tester);
  });

  testWidgets('R19.1 parte desigual que zera é recusada, não some calada', (
    tester,
  ) async {
    await start(tester);
    await typeAmount(tester, '1000');
    await tapAndSettle(tester, lazer);
    await markCustom(tester, {ana: '300', bia: '1'});
    await tapAndSettle(tester, find.byKey(const Key('amount-key-backspace')));
    await tapAndSettle(tester, save);

    expect(find.text(_tooSmall), findsOneWidget);
    expect(await rows(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('T06 a recusa aparece na tela em 320 dp a 200%', (tester) async {
    await start(tester);
    await markSplit(tester, [ana]);
    await typeAmount(tester, '1');
    await tapAndSettle(tester, lazer);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    await settle(tester);
    await tapVisible(tester, save);

    expect(tester.takeException(), isNull);
    expect(find.text(_tooSmall).hitTestable(), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R4.10 "Esqueceu algo?" também grava a marcação', (tester) async {
    await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 1),
    );
    await pumpApp(
      tester,
      db,
      today: DateTime.utc(2026, 10, 30, 12),
      files: FakeStatementFileSource()
        ..nextPick = cardCsv(['2026-10-08,Padaria Sao Jose,18.40']),
    );
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.receipt),
    );
    await settle(tester);
    await tapAndSettle(tester, find.text('Escolher arquivo'));
    Future<void> reach(Finder target) async {
      await tester.scrollUntilVisible(
        target,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, target);
    }

    await reach(find.textContaining(RegExp('^Ver ')));
    await reach(find.text('Esqueceu algo? Adicionar lançamento'));
    await typeAmount(tester, '4500');
    await tapAndSettle(tester, lazer);
    await markWhole(tester, ana);
    await tapAndSettle(tester, save);

    final added = (await rows()).singleWhere(
      (r) => r.origin == TransactionOrigin.manual,
    );
    expect(added.recordStatus, RecordStatus.staging);
    expect(await sharesByPerson(db, added.id), {ana: -4500});
    await unmountApp(tester);
  });

  testWidgets('T06 o campo "De quem é" é botão para o leitor de tela', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await start(tester);
    await openDetails(tester);
    await tester.ensureVisible(field);
    await settle(tester);

    final node = find.bySemanticsLabel(RegExp('De quem é'));
    expect(node, findsOneWidget);
    expect(
      tester.getSemantics(node),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T06 o campo se lê em 320 dp a ${(scale * 100).round()}%', (
      tester,
    ) async {
      await start(tester);
      await typeAmount(tester, '1000');
      await markSplit(tester, [ana]);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      await settle(tester);

      await tester.ensureVisible(detailsPill);
      await settle(tester);
      await openDetails(tester);
      await tester.ensureVisible(field);
      await settle(tester);

      expect(tester.takeException(), isNull);
      final texts = find.descendant(of: field, matching: find.byType(RichText));
      for (final element in texts.evaluate()) {
        final paragraph = element.renderObject! as RenderParagraph;
        expect(paragraph.didExceedMaxLines, isFalse);
      }
      for (final word in ['quem', 'deve', 'R\$']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: field,
            matching: find.textContaining(word, findRichText: true),
          ),
        );
        final at = paragraph.text.toPlainText().indexOf(word);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: at, extentOffset: at + word.length),
        );
        expect(boxes.map((b) => b.top).toSet(), hasLength(1), reason: word);
      }
      await unmountApp(tester);
    });
  }
}
