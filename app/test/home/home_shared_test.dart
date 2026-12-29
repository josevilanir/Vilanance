import 'dart:async';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/home/presentation/owed_card.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/application/people_providers.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/people/presentation/people_screen.dart';
import 'package:vilanance/people/presentation/person_screen.dart';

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

  Future<void> entry({
    required int cents,
    Map<String, int> shares = const {},
    int month = 10,
    bool income = false,
    TransactionType? type,
  }) async {
    final id = 'l${++sequence}';
    await insertManualEntry(
      db,
      id: id,
      accountId: wallet,
      cents: cents,
      date: DateTime.utc(2026, month, 5),
      income: income,
      type: type,
    );
    if (shares.isEmpty) return;
    await people.replaceShares(id, [
      for (final MapEntry(:key, :value) in shares.entries)
        PersonShare(key, income ? value : -value),
    ]);
  }

  Future<void> owe(String personId, int cents, {int month = 10}) =>
      entry(cents: cents, shares: {personId: cents}, month: month);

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
    tester.view.physicalSize = Size(width * 3, 2400 * 3);
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  String brl(String value) => 'R\$\u00a0$value';

  Finder row(String personId) => find.byKey(ValueKey(('owed', personId)));

  Finder inRow(String personId, String text) =>
      find.descendant(of: row(personId), matching: find.text(text));

  final totalLine = find.textContaining('com a parte dos outros');
  final card = find.textContaining('A receber');

  Future<void> back(WidgetTester tester) =>
      tap(tester, find.byType(BackButton));

  double top(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  testWidgets('R19.2 o mês mostra o meu em destaque e o total com a parte dos '
      'outros', (tester) async {
    final ana = await person('Ana');
    await entry(cents: 280000);
    await entry(cents: 50000, shares: {ana: 40000});
    await open(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('hero-spent')),
        matching: find.text('R\$ 2.900,00'),
      ),
      findsOneWidget,
    );
    final line = find.text('${brl('3.300,00')} com a parte dos outros');
    expect(line, findsOneWidget);
    expect(
      top(tester, line),
      greaterThan(top(tester, find.byKey(const Key('hero-spent')))),
    );
    expect(top(tester, line), lessThan(top(tester, find.text('Livre no mês'))));
    await unmountApp(tester);
  });

  testWidgets('R19.2 compra toda de outra pessoa mostra o total', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 5000);
    await open(tester);

    expect(find.text('${brl('50,00')} com a parte dos outros'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.2 sem parte dos outros não há linha de total', (
    tester,
  ) async {
    await entry(cents: 5000);
    await open(tester);

    expect(find.text('Gastos em outubro · em andamento'), findsOneWidget);
    expect(totalLine, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.4 mês só com Pix ligado a uma pessoa não mostra o total', (
    tester,
  ) async {
    final ana = await person('Ana');
    await entry(cents: 5000);
    await entry(cents: 3000, income: true, shares: {ana: 3000});
    await open(tester);

    expect(find.text('Gastos em outubro · em andamento'), findsOneWidget);
    expect(totalLine, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.3 estorno dos outros maior que a compra deles não mostra o '
      'total', (tester) async {
    final ana = await person('Ana');
    await entry(cents: 10000, shares: {ana: 1000});
    await entry(
      cents: 3000,
      income: true,
      type: TransactionType.refund,
      shares: {ana: 3000},
    );
    await open(tester);

    expect(find.text('Gastos em outubro · em andamento'), findsOneWidget);
    expect(totalLine, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.3 o card soma os meses até este e inclui a arquivada', (
    tester,
  ) async {
    final ana = await person('Ana');
    final bia = await person('Bia');
    await owe(ana, 3000, month: 9);
    await owe(ana, 1000);
    await owe(ana, 70000, month: 11);
    await owe(bia, 9000, month: 8);
    await people.archive(bia);
    await entry(cents: 1000);
    await open(tester);

    expect(find.text('A receber · ${brl('130,00')}'), findsOneWidget);
    expect(inRow(ana, 'Ana'), findsOneWidget);
    expect(inRow(ana, brl('40,00')), findsOneWidget);
    expect(inRow(bia, 'Bia'), findsOneWidget);
    expect(inRow(bia, brl('90,00')), findsOneWidget);
    expect(top(tester, row(bia)), lessThan(top(tester, row(ana))));
    expect(top(tester, card), greaterThan(top(tester, find.text('Gerenciar'))));
    expect(
      top(tester, card),
      lessThan(top(tester, find.text('Por categoria'))),
    );
    await unmountApp(tester);
  });

  testWidgets('R19.3 com uma pessoa o título não repete o total', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 4000);
    await open(tester);

    expect(find.text('A receber'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.3 quem só tem crédito ou parcela futura não entra', (
    tester,
  ) async {
    final ana = await person('Ana');
    final bia = await person('Bia');
    final caio = await person('Caio');
    await owe(ana, 4000);
    await entry(cents: 2000, income: true, shares: {bia: 2000});
    await owe(caio, 5000, month: 11);
    await open(tester);

    expect(find.text('A receber'), findsOneWidget);
    expect(row(ana), findsOneWidget);
    expect(row(bia), findsNothing);
    expect(row(caio), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 o card mostra as três maiores dívidas e o total de todas', (
    tester,
  ) async {
    final ana = await person('Ana');
    final bia = await person('Bia');
    final caio = await person('Caio');
    final duda = await person('Duda');
    await owe(ana, 1000);
    await owe(bia, 4000);
    await owe(caio, 2000);
    await owe(duda, 3000);
    await open(tester);

    expect(find.text('A receber · ${brl('100,00')}'), findsOneWidget);
    expect(row(ana), findsNothing);
    expect(top(tester, row(bia)), lessThan(top(tester, row(duda))));
    expect(top(tester, row(duda)), lessThan(top(tester, row(caio))));
    await unmountApp(tester);
  });

  testWidgets('R19.4 o crédito de uma pessoa não abate o total das outras', (
    tester,
  ) async {
    final ana = await person('Ana');
    final bia = await person('Bia');
    final caio = await person('Caio');
    await owe(ana, 1000);
    await owe(bia, 4000);
    await entry(cents: 2000, income: true, shares: {caio: 2000});
    await open(tester);

    expect(find.text('A receber · ${brl('50,00')}'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 rolar até o fim e voltar não faz o card recarregar', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 4000);
    await entry(cents: 5000);
    await open(tester, width: 320, scale: 2);
    tester.view.physicalSize = const Size(320 * 3, 400 * 3);
    await settle(tester);
    final scrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    final position = tester.state<ScrollableState>(scrollable).position;
    await tester.scrollUntilVisible(row(ana), 100, scrollable: scrollable);
    await settle(tester);
    final atCard = position.pixels;
    position.jumpTo(0);
    await settle(tester);
    expect(find.byType(OwedCard, skipOffstage: false), findsNothing);

    position.jumpTo(atCard);
    await tester.pump();

    expect(row(ana), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 "Ver todas" do card diz de quê ao leitor de tela', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await owe(await person('Ana'), 4000);
    await open(tester);

    expect(find.bySemanticsLabel('Ver todas as pessoas'), findsOneWidget);
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R19.3 sem dívida o card diz e oferece "Adicionar"', (
    tester,
  ) async {
    await person('Ana');
    await entry(cents: 5000);
    await open(tester);

    expect(find.text('Por categoria'), findsOneWidget);
    expect(find.text('A receber'), findsOneWidget);
    expect(find.text('Ninguém te deve agora'), findsOneWidget);
    expect(find.text('Adicionar'), findsOneWidget);
    expect(find.text('Ver todas'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 tocar na pessoa abre o detalhe e voltar mantém o Início', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 4000);
    await open(tester);

    expect(
      tester.getSemantics(row(ana)),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(tester.getSize(row(ana)).height, greaterThanOrEqualTo(48));
    await tap(tester, row(ana));
    expect(find.byType(PersonScreen), findsOneWidget);

    await back(tester);
    expect(tester.takeException(), isNull);
    expect(row(ana), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 "Ver todas" abre as Pessoas', (tester) async {
    final ana = await person('Ana');
    await owe(ana, 4000);
    await open(tester);

    await tap(tester, find.text('Ver todas'));
    expect(find.byType(PeopleScreen), findsOneWidget);

    await back(tester);
    expect(tester.takeException(), isNull);
    expect(row(ana), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.8 deixar de cobrar no detalhe tira a dívida do card', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 4000);
    await open(tester);
    await tap(tester, row(ana));

    await tap(tester, find.text('Não vou receber'));
    await tap(tester, find.widgetWithText(TextButton, 'Não vou receber').last);
    await back(tester);

    expect(tester.takeException(), isNull);
    expect(row(ana), findsNothing);
    expect(find.text('Ninguém te deve agora'), findsOneWidget);
    expect(totalLine, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.4 pagamento feito com o detalhe aberto aparece na volta', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 4000);
    await open(tester);
    await tap(tester, row(ana));

    await entry(cents: 1500, income: true, shares: {ana: 1500});
    await settle(tester);
    await back(tester);

    expect(tester.takeException(), isNull);
    expect(inRow(ana, brl('25,00')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 o card aparece em mês sem lançamento e não muda com o mês', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 4000, month: 9);
    await open(tester);

    expect(find.text('Lance seu primeiro gasto'), findsOneWidget);
    expect(inRow(ana, brl('40,00')), findsOneWidget);
    expect(
      top(tester, card),
      lessThan(top(tester, find.text('Lance seu primeiro gasto'))),
    );

    for (final _ in [1, 2]) {
      await tap(tester, find.byTooltip('Mês anterior'));
      expect(inRow(ana, brl('40,00')), findsOneWidget);
    }
    await unmountApp(tester);
  });

  testWidgets('R19.3 na virada do mês a parcela entra no card ao retomar', (
    tester,
  ) async {
    final ana = await person('Ana');
    await owe(ana, 3000);
    await owe(ana, 20000, month: 11);
    var now = testToday;
    await open(tester, clock: () => now);
    expect(inRow(ana, brl('30,00')), findsOneWidget);

    await background(
      tester,
      whileAway: () async => now = DateTime.utc(2026, 11, 2, 12),
    );

    expect(inRow(ana, brl('230,00')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 o modo discreto esconde os valores, também no leitor de '
      'tela', (tester) async {
    final semantics = tester.ensureSemantics();
    final ana = await person('Ana');
    final bia = await person('Bia');
    await entry(cents: 10000, shares: {ana: 4000});
    await owe(bia, 3000);
    await open(tester);

    await tap(tester, find.byTooltip('Ocultar valores'));

    const masked = 'R\$\u00a0••••';
    expect(find.text('$masked com a parte dos outros'), findsOneWidget);
    expect(find.text('A receber · $masked'), findsOneWidget);
    expect(inRow(ana, masked), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+,\d{2}')), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'\d+,\d{2}')), findsNothing);
    semantics.dispose();
    await unmountApp(tester);
  });

  final addButton = find.text('Adicionar');
  final ownerPill = find.byKey(const Key('lancar-owner'));

  Finder pillText(String text) =>
      find.descendant(of: ownerPill, matching: find.text(text));

  testWidgets('R19.3 "Adicionar" pergunta quem paga, abre o + Lançar com ela e '
      'o salvo vira dívida, não gasto', (tester) async {
    final ana = await person('Ana');
    await entry(cents: 5000);
    await open(tester);

    await tap(tester, addButton);
    expect(find.text('Quem vai te pagar?'), findsOneWidget);
    expect(find.text('Minha'), findsNothing);
    expect(find.text('Dividir'), findsNothing);
    await tap(tester, find.byKey(ValueKey('owner-$ana')));

    expect(pillText('De Ana'), findsOneWidget);
    await typeAmount(tester, '4000');
    await tap(tester, find.byKey(const Key('category-Lazer')));
    await tap(tester, find.byKey(const Key('lancar-save')));

    expect(inRow(ana, brl('40,00')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('hero-spent')),
        matching: find.text('R\$ 50,00'),
      ),
      findsOneWidget,
    );
    expect(find.text('Adicionar'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T06 pelo "Adicionar", "Salvar e outro" mantém a última pessoa '
      'escolhida', (tester) async {
    final ana = await person('Ana');
    final bia = await person('Bia');
    await open(tester);
    await tap(tester, addButton);
    await tap(tester, find.byKey(ValueKey('owner-$ana')));
    await tap(tester, ownerPill);
    await tap(tester, find.byKey(ValueKey('owner-$bia')));

    await tap(tester, find.byKey(const Key('category-Lazer')));
    for (final digits in ['1000', '2000']) {
      await typeAmount(tester, digits);
      await tap(tester, find.byKey(const Key('lancar-save-and-new')));
      expect(pillText('De Bia'), findsOneWidget);
    }
    await tap(tester, find.byTooltip('Fechar'));

    expect(inRow(bia, brl('30,00')), findsOneWidget);
    expect(row(ana), findsNothing);
    await unmountApp(tester);
  });

  for (final (name, toggle) in <(String, Future<void> Function(WidgetTester))>[
    (
      'Entrada',
      (tester) async {
        await tap(tester, find.text('Entrada'));
        expect(ownerPill, findsNothing);
        await tap(tester, find.text('Gasto'));
      },
    ),
    (
      'transferência própria',
      (tester) async {
        for (var i = 0; i < 2; i++) {
          await tap(tester, find.textContaining('detalhe'));
          await tap(tester, find.byType(Switch));
          await tap(tester, find.text('Pronto'));
          expect(ownerPill, i == 0 ? findsNothing : findsOneWidget);
        }
      },
    ),
  ]) {
    testWidgets('R19.3 pelo "Adicionar", passar por $name e voltar a Gasto '
        'mantém a dívida de quem paga', (tester) async {
      final ana = await person('Ana');
      await open(tester);
      await tap(tester, addButton);
      await tap(tester, find.byKey(ValueKey('owner-$ana')));

      await toggle(tester);

      expect(pillText('De Ana'), findsOneWidget);
      await typeAmount(tester, '5000');
      await tap(tester, find.byKey(const Key('category-Lazer')));
      await tap(tester, find.byKey(const Key('lancar-save')));
      expect(inRow(ana, brl('50,00')), findsOneWidget);
      await unmountApp(tester);
    });
  }

  testWidgets('R19.3 fechar "Quem vai te pagar?" não abre o + Lançar', (
    tester,
  ) async {
    await person('Ana');
    await open(tester);
    await tap(tester, addButton);

    await tester.tapAt(const Offset(20, 20));
    await settle(tester);

    expect(find.byType(BottomSheet), findsNothing);
    expect(ownerPill, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 "Adicionar" diz de quê ao leitor de tela e tem 48 dp', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);

    final node = find.bySemanticsLabel('Adicionar a receber');
    expect(
      tester.getSemantics(node),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(tester.getSize(node).height, greaterThanOrEqualTo(48));
    semantics.dispose();
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T02 card sem dívida se lê em 320 dp a ${scale}x', (
      tester,
    ) async {
      await open(tester, width: 320, scale: scale);

      expect(tester.takeException(), isNull);
      for (final text in ['Ninguém te deve agora', 'Adicionar']) {
        expectWholeWords(tester, find.text(text), text);
      }
      await unmountApp(tester);
    });
  }

  for (final (name, override) in [
    (
      'dos saldos',
      personBalancesProvider.overrideWith(
        (ref) => Stream<Map<String, PersonBalance>>.error(StateError('x')),
      ),
    ),
    (
      'das pessoas',
      allPeopleProvider.overrideWith(
        (ref) => Stream<List<PersonRow>>.error(StateError('x')),
      ),
    ),
  ]) {
    testWidgets('T02 falha na leitura $name é dita no card', (tester) async {
      await owe(await person('Ana'), 4000);
      await entry(cents: 5000);
      await open(tester, overrides: [override]);

      expect(find.text('Não consegui ler o que há a receber.'), findsOneWidget);
      expect(find.text('Por categoria'), findsOneWidget);
      await unmountApp(tester);
    });
  }

  testWidgets('T02 enquanto carrega, o card não ocupa espaço', (tester) async {
    final pending = StreamController<Map<String, PersonBalance>>.broadcast();
    addTearDown(pending.close);
    final ana = await person('Ana');
    await owe(ana, 4000);
    await entry(cents: 1000);
    await open(
      tester,
      overrides: [personBalancesProvider.overrideWith((ref) => pending.stream)],
    );

    expect(card, findsNothing);
    expect(tester.getSize(find.byType(OwedCard)).height, 0);
    final empty = top(tester, find.text('Por categoria'));

    pending.add({ana: const PersonBalance(dueCents: 0, futureCents: 0)});
    await settle(tester);
    expect(find.text('Ninguém te deve agora'), findsOneWidget);
    expect(top(tester, find.text('Por categoria')), greaterThan(empty));

    pending.add({ana: const PersonBalance(dueCents: 4000, futureCents: 0)});
    await settle(tester);
    expect(row(ana), findsOneWidget);
    expect(find.text('Ninguém te deve agora'), findsNothing);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T02 total e card se leem em 320 dp a ${scale}x', (
      tester,
    ) async {
      final ana = await person('Maria Eduarda');
      final bia = await person('Bia');
      await owe(ana, 123400);
      await owe(bia, 100000);
      await open(tester, width: 320, scale: scale);

      expect(tester.takeException(), isNull);
      final line = '${brl('2.234,00')} com a parte dos outros';
      expectWholeWords(
        tester,
        find.text(line),
        line,
        inOneLine: [brl('2.234,00')],
      );
      final title = 'A receber · ${brl('2.234,00')}';
      expectWholeWords(
        tester,
        find.text(title),
        title,
        inOneLine: ['A receber', brl('2.234,00')],
      );
      expectWholeWords(
        tester,
        inRow(ana, 'Maria Eduarda'),
        'Maria Eduarda',
        inOneLine: ['Maria Eduarda'],
      );
      expectWholeWords(tester, inRow(ana, brl('1.234,00')), brl('1.234,00'));
      await unmountApp(tester);
    });
  }
}
