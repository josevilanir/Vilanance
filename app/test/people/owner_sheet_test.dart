import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/people/application/owner_choice.dart';
import 'package:vilanance/people/application/people_service.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/people/presentation/owner_sheet.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(loadAppFonts);

  late AppDatabase db;
  late PeopleRepository repo;
  late String ana;
  late String bia;
  late List<OwnerChoice?> results;

  Future<void> open(
    WidgetTester tester, {
    int amountCents = -10000,
    OwnerChoice current = const OwnerMine(),
    bool isIncome = false,
  }) async {
    unawaited(
      showOwnerSheet(
        tester.element(find.byType(Scaffold).first),
        amountCents: amountCents,
        current: current,
        isIncome: isIncome,
      ).then(results.add),
    );
    await settle(tester);
  }

  Future<void> setUpApp(
    WidgetTester tester, {
    List<Override> overrides = const [],
  }) async {
    db = openTestDatabase();
    repo = PeopleRepository(db);
    ana = await repo.create(name: 'Ana', now: DateTime.utc(2026, 1, 1));
    bia = await repo.create(name: 'Bia', now: DateTime.utc(2026, 1, 2));
    results = [];
    await pumpApp(tester, db, overrides: overrides);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder field(String id) => find.descendant(
    of: find.byKey(ValueKey('share-$id')),
    matching: find.byType(TextField),
  );

  String valueOf(WidgetTester tester, String id) =>
      tester.widget<TextField>(field(id)).controller!.text;

  Future<void> type(WidgetTester tester, String id, String digits) async {
    await tester.ensureVisible(field(id));
    await tester.enterText(field(id), digits);
    await settle(tester);
  }

  bool canConclude(WidgetTester tester) =>
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Concluir'))
          .onPressed !=
      null;

  Future<void> conclude(WidgetTester tester) =>
      tap(tester, find.text('Concluir'));

  Future<void> createByName(WidgetTester tester, String name) async {
    await tap(tester, find.text('Nova pessoa'));
    await tester.enterText(find.byKey(const Key('new-person-name')), name);
    await tap(tester, find.byTooltip('Adicionar'));
  }

  testWidgets('R19.1 um toque na pessoa leva a compra inteira', (tester) async {
    await setUpApp(tester);
    await open(tester);

    expect(find.text('De quem é essa compra?'), findsOneWidget);
    await tap(tester, find.text('Ana'));

    expect(results, [OwnerWhole(ana)]);
    expect(find.text('De quem é essa compra?'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.1 "Minha" desmarca', (tester) async {
    await setUpApp(tester);
    await open(tester, current: OwnerWhole(ana));

    await tap(tester, find.text('Minha'));

    expect(results, [const OwnerMine()]);
    await unmountApp(tester);
  });

  testWidgets('R19.1 dois toques seguidos fecham só a folha', (tester) async {
    await setUpApp(tester);
    await open(tester);

    await tester.tap(find.text('Ana'));
    await tester.tap(find.text('Bia'), warnIfMissed: false);
    await settle(tester);

    expect(results, [OwnerWhole(ana)]);
    expect(tester.takeException(), isNull);
    expect(find.byType(Scaffold), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('R19.11 pessoa criada depois de fechar não fecha a tela', (
    tester,
  ) async {
    final gate = Completer<void>();
    await setUpApp(
      tester,
      overrides: [
        peopleServiceProvider.overrideWith(
          (ref) => _HeldPeopleService(
            gate.future,
            people: ref.watch(peopleRepositoryProvider),
            transactions: ref.watch(transactionsRepositoryProvider),
            clock: ref.watch(clockProvider),
          ),
        ),
      ],
    );
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('tela de baixo')),
        ),
      ),
    );
    await settle(tester);
    unawaited(
      showOwnerSheet(
        tester.element(find.text('tela de baixo')),
        amountCents: -10000,
      ).then(results.add),
    );
    await settle(tester);
    await tap(tester, find.text('Nova pessoa'));
    await tester.enterText(find.byKey(const Key('new-person-name')), 'Caio');
    await tester.tap(find.byTooltip('Adicionar'));

    navigator.pop();
    await tester.pump();
    gate.complete();
    await settle(tester);

    expect(find.text('tela de baixo'), findsOneWidget);
    expect(results, [null]);
    await unmountApp(tester);
  });

  testWidgets('R19.4 entrada pergunta de quem veio e não divide', (
    tester,
  ) async {
    await setUpApp(tester);
    await open(tester, amountCents: 5000, isIncome: true);

    expect(find.text('De quem veio?'), findsOneWidget);
    expect(find.text('Dividir'), findsNothing);
    expect(find.text('Minha'), findsNothing);
    await tap(tester, find.text('De ninguém'));

    expect(results, [const OwnerMine()]);
    await unmountApp(tester);
  });

  testWidgets('R19.1 dividir oferece partes iguais com a sobra para a dona', (
    tester,
  ) async {
    await setUpApp(tester);
    await open(tester);

    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));
    await tap(tester, find.text('Bia'));

    expect(valueOf(tester, ana), '33,33');
    expect(valueOf(tester, bia), '33,33');
    expect(find.text('Sua parte: R\$ 33,34'), findsOneWidget);
    await conclude(tester);

    expect(results, [
      OwnerEqualSplit([ana, bia]),
    ]);
    await unmountApp(tester);
  });

  testWidgets('R19.1 dois toques na mesma pessoa antes do quadro desmarcam', (
    tester,
  ) async {
    await setUpApp(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));

    await tester.tap(find.text('Ana'));
    await tester.tap(find.text('Ana'));
    await settle(tester);

    expect(field(ana), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.1 valor por pessoa fica com o total de referência', (
    tester,
  ) async {
    await setUpApp(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));
    await tap(tester, find.text('Bia'));

    await type(tester, ana, '4000');

    expect(valueOf(tester, bia), '33,33');
    expect(find.text('Sua parte: R\$ 26,67'), findsOneWidget);
    await conclude(tester);

    expect(results, [
      OwnerCustom([
        PersonShare(ana, -4000),
        PersonShare(bia, -3333),
      ], totalCents: -10000),
    ]);
    await unmountApp(tester);
  });

  testWidgets('R19.1 soma acima do total não conclui e diz quanto passou', (
    tester,
  ) async {
    await setUpApp(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));

    await type(tester, ana, '12050');

    expect(find.text('Passou R\$ 20,50 do valor.'), findsOneWidget);
    expect(canConclude(tester), isFalse);
    await conclude(tester);
    expect(results, isEmpty);

    await tap(tester, find.text('Partes iguais'));
    expect(valueOf(tester, ana), '50,00');
    expect(canConclude(tester), isTrue);
    await unmountApp(tester);
  });

  testWidgets('R19.1 parte zerada não conclui', (tester) async {
    await setUpApp(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));

    await type(tester, ana, '');

    expect(find.text('Falta o valor de Ana.'), findsOneWidget);
    expect(canConclude(tester), isFalse);
    await unmountApp(tester);
  });

  testWidgets('R19.1 sem valor ainda, dividir é só em partes iguais', (
    tester,
  ) async {
    await setUpApp(tester);
    await open(tester, amountCents: 0);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));
    await tap(tester, find.text('Bia'));

    expect(find.byType(TextField), findsNothing);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.textContaining('R\$'),
      ),
      findsNothing,
    );
    await conclude(tester);

    expect(results, [
      OwnerEqualSplit([ana, bia]),
    ]);
    await unmountApp(tester);
  });

  testWidgets('R19.11 nova pessoa já fica escolhida', (tester) async {
    await setUpApp(tester);
    await open(tester);

    await createByName(tester, 'Caio');

    final caio = (await repo.all()).singleWhere((p) => p.name == 'Caio');
    expect(results, [OwnerWhole(caio.id)]);
    await unmountApp(tester);
  });

  testWidgets('R19.11 nome repetido reaproveita a pessoa', (tester) async {
    await setUpApp(tester);
    await repo.archive(bia);
    await settle(tester);
    await open(tester);

    await createByName(tester, '  bia ');

    expect(results, [OwnerWhole(bia)]);
    expect(await repo.all(), hasLength(2));
    await unmountApp(tester);
  });

  testWidgets('R19.11 nova pessoa na divisão entra marcada', (tester) async {
    await setUpApp(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));

    await createByName(tester, 'Caio');

    final caio = (await repo.all()).singleWhere((p) => p.name == 'Caio');
    expect(valueOf(tester, caio.id), '33,33');
    await conclude(tester);
    expect(results, [
      OwnerEqualSplit([ana, caio.id]),
    ]);
    await unmountApp(tester);
  });

  testWidgets('R19.11 falha ao criar mostra o motivo sem fechar a folha', (
    tester,
  ) async {
    await setUpApp(tester);
    await open(tester);

    await createByName(tester, '   ');
    expect(find.text('Escreva um nome.'), findsOneWidget);

    await db.customStatement(
      'CREATE TRIGGER fail_person BEFORE INSERT ON people '
      "BEGIN SELECT RAISE(ABORT, 'x'); END",
    );
    await tester.enterText(find.byKey(const Key('new-person-name')), 'Caio');
    await tap(tester, find.byTooltip('Adicionar'));

    expect(find.text('Não consegui criar a pessoa.'), findsOneWidget);
    expect(find.text('De quem é essa compra?'), findsOneWidget);
    expect(results, isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R19.11 arquivada que já está na compra aparece com o nome', (
    tester,
  ) async {
    await setUpApp(tester);
    await repo.archive(bia);
    await settle(tester);

    await open(tester);
    expect(find.text('Bia'), findsNothing);
    await tap(tester, find.text('Minha'));

    await open(tester, current: OwnerWhole(bia));
    expect(find.text('Bia'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.1 concluir sem tocar não muda as partes', (tester) async {
    await setUpApp(tester);
    final cases = <(List<PersonShare>, int)>[
      ([PersonShare(ana, -7001), PersonShare(bia, -12)], -10000),
      ([PersonShare(ana, 333), PersonShare(bia, 667)], 1000),
      ([PersonShare(bia, -3333), PersonShare(ana, -3333)], -10000),
      ([PersonShare(ana, -4000)], -10000),
    ];
    for (final (shares, amount) in cases) {
      final current = OwnerChoice.fromShares(shares, amount);
      await open(tester, amountCents: amount, current: current);
      await conclude(tester);

      expect(results.removeLast(), same(current), reason: '$shares');
    }
    await unmountApp(tester);
  });

  testWidgets('R19.1 com o total mudado, reabrir mostra e guarda a escolha', (
    tester,
  ) async {
    await setUpApp(tester);
    final current = OwnerCustom([PersonShare(ana, -3333)], totalCents: -10000);

    await open(tester, amountCents: -20000, current: current);
    expect(valueOf(tester, ana), '66,66');
    await conclude(tester);
    await open(tester, amountCents: 0, current: current);
    await conclude(tester);

    expect(results, [same(current), same(current)]);
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto esconde os valores', (tester) async {
    await setUpApp(tester);
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await settle(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));

    expect(tester.widget<TextField>(field(ana)).obscureText, isTrue);
    expect(find.text('Sua parte: R\$ ••••'), findsOneWidget);
    await type(tester, ana, '12000');
    expect(find.text('Passou R\$ •••• do valor.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.1 cada opção é um botão para o leitor de tela', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await setUpApp(tester);
    await open(tester);

    for (final label in ['Minha', 'Ana', 'Nova pessoa', 'Dividir']) {
      expect(
        tester.getSemantics(find.text(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R19.1 linha da divisão e campo para o leitor de tela', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await setUpApp(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));

    expect(
      tester.getSemantics(find.text('Ana')),
      isSemantics(
        label: 'Ana',
        isButton: true,
        hasTapAction: true,
        hasCheckedState: true,
        isChecked: true,
      ),
    );
    final node = tester.getSemantics(
      find.descendant(of: field(ana), matching: find.byType(EditableText)),
    );
    expect(node, isSemantics(isTextField: true));
    expect(node.label, contains('Parte de Ana'));
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto não expõe o valor ao leitor de tela', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await setUpApp(tester);
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await settle(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));
    await type(tester, ana, '4321');

    final exposed = <String>[];
    void visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      exposed.addAll([data.label, data.value, data.hint]);
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(tester.getSemantics(find.byType(BottomSheet)));
    final editable = tester.renderObject<RenderEditable>(
      find
          .descendant(
            of: field(ana),
            matching: find.byElementPredicate(
              (e) => e.renderObject is RenderEditable,
            ),
          )
          .first,
    );
    exposed.add(editable.text!.toPlainText());
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Text),
      ),
    )) {
      exposed.add(text.data ?? '');
    }

    exposed.removeWhere((text) => text == '0,00');
    expect(exposed.join('|'), contains('Parte de Ana'));
    expect(exposed.join('|'), isNot(matches(RegExp(r'\d,\d\d'))));
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R19.1 o problema é anunciado pelo leitor de tela', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await setUpApp(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));
    await tap(tester, find.text('Ana'));
    await type(tester, ana, '12050');

    expect(
      tester.getSemantics(find.text('Passou R\$ 20,50 do valor.')),
      isSemantics(isLiveRegion: true),
    );
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R19.1 quem ficou sem parte no total menor não vem marcado', (
    tester,
  ) async {
    await setUpApp(tester);
    final current = OwnerCustom([
      PersonShare(ana, -9999),
      PersonShare(bia, -1),
    ], totalCents: -10000);
    await open(tester, amountCents: -100, current: current);

    expect(valueOf(tester, ana), '1,00');
    expect(field(bia), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(ValueKey('split-$bia')),
        matching: find.byIcon(Icons.check_box_outline_blank_rounded),
      ),
      findsOneWidget,
    );
    await conclude(tester);

    expect(results, [same(current)]);
    await unmountApp(tester);
  });

  testWidgets('R19.1 sem valor, partes desiguais não se dizem iguais', (
    tester,
  ) async {
    await setUpApp(tester);
    final current = OwnerCustom([
      PersonShare(ana, -4000),
      PersonShare(bia, -1000),
    ], totalCents: -10000);
    await open(tester, amountCents: 0, current: current);

    expect(
      find.text('Digite o valor da compra para mudar as partes.'),
      findsOneWidget,
    );
    expect(find.text('Partes iguais.'), findsNothing);

    await tap(tester, find.text('Bia'));

    expect(find.text('Partes iguais.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.1 com altura folgada o rodapé fica fixo', (tester) async {
    await setUpApp(tester);
    await open(tester);
    await tap(tester, find.text('Dividir'));

    expect(
      find.ancestor(
        of: find.text('Concluir'),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
    await unmountApp(tester);
  });

  for (final (size, keyboard, scale) in [
    (const Size(640, 360), 200.0, 1.0),
    (const Size(320, 640), 280.0, 2.0),
  ]) {
    testWidgets('R19.1 campo focado fica visível em ${size.width.round()}x'
        '${size.height.round()} a ${scale}x com teclado', (tester) async {
      await setUpApp(tester);
      tester.view.physicalSize = size * 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      await open(tester);
      await tap(tester, find.text('Dividir'));
      await tap(tester, find.text('Ana'));
      await type(tester, ana, '12050');
      await tester.showKeyboard(field(ana));
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
      await settle(tester);

      final top = size.height - keyboard;
      final rect = tester.getRect(field(ana));
      final viewport = tester.getRect(
        find
            .ancestor(
              of: field(ana),
              matching: find.byType(SingleChildScrollView),
            )
            .first,
      );
      expect(rect.bottom, lessThanOrEqualTo(top));
      expect(rect.bottom, lessThanOrEqualTo(viewport.bottom));
      expect(rect.top, greaterThanOrEqualTo(viewport.top));
      expect(field(ana).hitTestable(), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);

      final done = find.widgetWithText(FilledButton, 'Concluir');
      expect(
        find.ancestor(of: done, matching: find.byType(SingleChildScrollView)),
        findsOneWidget,
      );
      await tester.ensureVisible(done);
      await settle(tester);
      expect(done.hitTestable(), findsOneWidget);
      expect(tester.getRect(done).bottom, lessThanOrEqualTo(top));
      expect(find.text('Passou R\$ 20,50 do valor.'), findsOneWidget);
      expect(find.text('Partes iguais'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('R19.1 nome e valor se leem em 320 dp a ${scale}x', (
      tester,
    ) async {
      await setUpApp(tester);
      final long = await repo.create(name: 'Fernanda Albuquerque');
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      await open(tester, amountCents: -12345678);

      void expectReadable(String text) {
        final finder = find.text(text);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: finder, matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        for (final word in RegExp(r'\S+').allMatches(text)) {
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: word.start, extentOffset: word.end),
          );
          expect(
            {for (final b in boxes) b.top.round()},
            hasLength(1),
            reason: word[0],
          );
        }
      }

      expectReadable('Fernanda Albuquerque');
      await tap(tester, find.text('Dividir'));
      await tap(tester, find.text('Fernanda Albuquerque'));

      expectReadable('Fernanda Albuquerque');
      expectReadable('Sua parte: R\$ 61.728,39');
      final input = tester.renderObject<RenderBox>(
        find.descendant(of: field(long), matching: find.byType(EditableText)),
      );
      final painter = TextPainter(
        text: TextSpan(
          text: '61.728,39',
          style: tester
              .widget<EditableText>(
                find.descendant(
                  of: field(long),
                  matching: find.byType(EditableText),
                ),
              )
              .style,
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.linear(scale),
      )..layout();
      expect(input.size.width, greaterThanOrEqualTo(painter.width));
      painter.dispose();
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });

    testWidgets('R19.1 teclado aberto não esconde o nome novo a ${scale}x', (
      tester,
    ) async {
      await setUpApp(tester);
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      await open(tester);
      const top = 640 - 280;

      void expectAboveKeyboard(Finder finder) =>
          expect(tester.getRect(finder).bottom, lessThanOrEqualTo(top));

      await tap(tester, find.text('Nova pessoa'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280 * 3);
      await settle(tester);
      expectAboveKeyboard(find.byKey(const Key('new-person-name')));
      expectAboveKeyboard(find.byTooltip('Adicionar'));

      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }
}

class _HeldPeopleService extends PeopleService {
  _HeldPeopleService(
    this.gate, {
    required super.people,
    required super.transactions,
    required super.clock,
  });

  final Future<void> gate;

  @override
  Future<PersonRow> createPerson(String name) async {
    await gate;
    return super.createPerson(name);
  }
}
