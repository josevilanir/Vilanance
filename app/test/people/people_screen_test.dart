import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/application/people_providers.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';
import '../support/type_amount.dart';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late PeopleRepository people;
  late String wallet;

  setUp(() async {
    db = openTestDatabase();
    people = PeopleRepository(db);
    wallet = await AccountsRepository(db).create(
      name: 'Carteira',
      institution: Institution.other,
      kind: AccountKind.wallet,
      now: DateTime.utc(2026),
    );
  });

  var sequence = 0;

  Future<String> person(String name) =>
      people.create(name: name, now: DateTime.utc(2026, 1, 1, ++sequence));

  Future<void> owe(
    String personId,
    int cents, {
    int month = 10,
    bool income = false,
  }) async {
    final id = 'l${++sequence}';
    await insertManualEntry(
      db,
      id: id,
      accountId: wallet,
      cents: cents,
      date: DateTime.utc(2026, month, 5),
      income: income,
    );
    await people.replaceShares(id, [
      PersonShare(personId, income ? cents : -cents),
    ]);
  }

  Future<void> open(
    WidgetTester tester, {
    double width = 412,
    double scale = 1,
    DateTime Function()? clock,
    List<Override> overrides = const [],
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, db, clock: clock, overrides: overrides);
    tester.view.physicalSize = Size(width * 3, 1600 * 3);
    await settle(tester);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.ensureVisible(find.text('Pessoas'));
    await settle(tester);
    await tester.tap(find.text('Pessoas'));
    await settle(tester);
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('T15 sem ninguém, a tela explica como marcar uma compra', (
    tester,
  ) async {
    await open(tester);

    expect(find.textContaining('Ninguém por aqui ainda.'), findsOneWidget);
    expect(find.textContaining('De quem é'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets(
    'R19.3 sem ninguém, "Adicionar" cria a pessoa e abre o + Lançar',
    (tester) async {
      await open(tester);

      await tester.tap(find.text('Adicionar'));
      await settle(tester);
      expect(find.text('Quem vai te pagar?'), findsOneWidget);
      await tester.tap(find.text('Nova pessoa'));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('new-person-name')), 'Duda');
      await tester.tap(find.byTooltip('Adicionar'));
      await settle(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('lancar-owner')),
          matching: find.text('De Duda'),
        ),
        findsOneWidget,
      );
      await typeAmount(tester, '2500');
      await tester.tap(find.byKey(const Key('category-Lazer')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('lancar-save')));
      await settle(tester);
      expect(find.textContaining('Duda deve'), findsOneWidget);
      expect(find.textContaining('25,00'), findsWidgets);
      expect(find.text('Adicionar'), findsOneWidget);
      await unmountApp(tester);
    },
  );

  testWidgets('R19.3 com gente na lista, "Adicionar" segue ao alcance', (
    tester,
  ) async {
    final ana = await person('Ana');
    await open(tester);

    await tester.tap(find.text('Adicionar'));
    await settle(tester);
    await tester.tap(find.byKey(ValueKey('owner-$ana')));
    await settle(tester);

    expect(find.text('De Ana'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.3 a lista diz quanto cada pessoa deve até este mês e nas '
      'parcelas futuras', (tester) async {
    final ana = await person('Ana');
    final bia = await person('Bia');
    await owe(ana, 3000, month: 9);
    await owe(ana, 20000, month: 11);
    await owe(bia, 1500);
    await open(tester);

    expect(find.text('Ana deve R\$\u00a0230,00'), findsOneWidget);
    expect(
      find.text(
        'Até este mês: R\$\u00a030,00\nEm parcelas futuras: R\$\u00a0200,00',
      ),
      findsOneWidget,
    );
    expect(find.text('Bia deve R\$\u00a015,00'), findsOneWidget);
    expect(find.textContaining('R\$\u00a015,00\nEm'), findsNothing);
    expect(find.text('SEM DÍVIDA'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.4 crédito sai escrito como crédito', (tester) async {
    final ana = await person('Ana');
    await owe(ana, 1000, income: true);
    await open(tester);

    expect(find.text('Ana tem R\$\u00a010,00 de crédito'), findsOneWidget);
    expect(find.textContaining('-R\$'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.3 crédito agora e dívida depois não se compensam', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 1000, income: true);
    await owe(ana, 20000, month: 11);
    await open(tester);

    expect(
      find.text('Ana tem R\$\u00a010,00 de crédito até este mês'),
      findsOneWidget,
    );
    expect(
      find.text('Ana deve R\$\u00a0200,00 em parcelas futuras'),
      findsOneWidget,
    );
    expect(find.textContaining('190,00'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 zerada e arquivada sem dívida ficam à parte; arquivada com '
      'dívida fica junto das que devem', (tester) async {
    final zero = await person('Zeca');
    final paid = await person('Paula');
    final owing = await person('Olga');
    await person('Duda');
    await owe(owing, 700);
    await owe(paid, 500, income: true);
    await owe(zero, 100);
    await owe(zero, 100, income: true);
    await people.archive(paid);
    await people.archive(owing);
    await open(tester);

    final aside = top(tester, 'SEM DÍVIDA');
    expect(top(tester, 'Olga deve R\$\u00a07,00'), lessThan(aside));
    expect(top(tester, 'Zeca não deve nada'), greaterThan(aside));
    expect(top(tester, 'Duda não deve nada'), greaterThan(aside));
    expect(
      top(tester, 'Paula tem R\$\u00a05,00 de crédito'),
      greaterThan(aside),
    );
    expect(find.text('Arquivada'), findsNWidgets(2));
    await unmountApp(tester);
  });

  testWidgets('R13.5 o modo discreto esconde os valores', (tester) async {
    final ana = await person('Ana');
    await owe(ana, 3000);
    await owe(ana, 20000, month: 11);
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await open(tester);

    expect(find.text('Ana deve R\$\u00a0••••'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d,\d{2}')), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'\d,\d{2}')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 carregando não mostra o estado vazio', (tester) async {
    await pumpApp(
      tester,
      db,
      overrides: [
        personBalancesProvider.overrideWithValue(const AsyncValue.loading()),
      ],
    );
    final context = tester.element(find.byType(Scaffold).first);
    unawaited(GoRouter.of(context).push('/pessoas'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('Ninguém por aqui'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 falha ao ler diz que não conseguiu', (tester) async {
    await open(
      tester,
      overrides: [
        personBalancesProvider.overrideWithValue(
          AsyncValue.error(StateError('x'), StackTrace.empty),
        ),
      ],
    );

    expect(find.text('Não consegui ler as pessoas.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 crédito agora e dívida igual depois não vai para "Sem '
      'dívida"', (tester) async {
    final ana = await person('Ana');
    await person('Duda');
    await owe(ana, 200, income: true);
    await owe(ana, 200, month: 11);
    await open(tester);

    expect(
      top(tester, 'Ana tem R\$\u00a02,00 de crédito até este mês'),
      lessThan(top(tester, 'SEM DÍVIDA')),
    );
    await unmountApp(tester);
  });

  testWidgets('T15 arquivada com mais crédito que dívida futura fica junto das '
      'que devem', (tester) async {
    final ana = await person('Ana');
    await person('Duda');
    await owe(ana, 300, income: true);
    await owe(ana, 100, month: 11);
    await people.archive(ana);
    await open(tester);

    expect(
      top(tester, 'Ana tem R\$\u00a03,00 de crédito até este mês'),
      lessThan(top(tester, 'SEM DÍVIDA')),
    );
    await unmountApp(tester);
  });

  testWidgets('R19.3 na virada do mês a lista aberta passa a parcela para até '
      'este mês ao retomar o app', (tester) async {
    final ana = await person('Ana');
    await owe(ana, 3000);
    await owe(ana, 20000, month: 11);
    var now = testToday;
    await open(tester, clock: () => now);
    expect(
      find.text(
        'Até este mês: R\$\u00a030,00\nEm parcelas futuras: R\$\u00a0200,00',
      ),
      findsOneWidget,
    );

    await background(
      tester,
      whileAway: () async => now = DateTime.utc(2026, 11, 2, 12),
    );

    expect(find.text('Ana deve R\$\u00a0230,00'), findsOneWidget);
    expect(find.textContaining('parcelas futuras'), findsNothing);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T15 nome e valor se leem em 320 dp a ${scale}x', (
      tester,
    ) async {
      final ana = await person('Maria Eduarda');
      await owe(ana, 123400);
      await owe(ana, 123400, month: 11);
      await open(tester, width: 320, scale: scale);

      expect(tester.takeException(), isNull);
      const title = 'Maria Eduarda deve R\$\u00a02.468,00';
      expectWholeWords(
        tester,
        find.text(title),
        title,
        inOneLine: ['Maria Eduarda', 'R\$\u00a02.468,00'],
      );
      const split =
          'Até este mês: R\$\u00a01.234,00\nEm parcelas futuras: R\$\u00a01.234,00';
      expectWholeWords(
        tester,
        find.text(split),
        split,
        inOneLine: ['R\$\u00a01.234,00'],
      );
      await unmountApp(tester);
    });
  }
}
