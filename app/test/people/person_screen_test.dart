import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/application/people_providers.dart';
import 'package:vilanance/people/application/people_service.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/people/presentation/person_entry_tile.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/presentation/detail/detail_screen.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late PeopleRepository people;
  late String wallet;
  late String ana;

  setUp(() async {
    db = openTestDatabase();
    people = PeopleRepository(db);
    wallet = await AccountsRepository(db).create(
      name: 'Carteira',
      institution: Institution.other,
      kind: AccountKind.wallet,
      now: DateTime.utc(2026),
    );
    ana = await people.create(name: 'Ana', now: DateTime.utc(2026, 1, 1));
  });

  Future<void> entry(
    String id, {
    required int cents,
    required int share,
    DateTime? date,
    bool income = false,
    TransactionType? type,
    RecordStatus status = RecordStatus.confirmed,
    String? description,
    int? number,
    int? total,
    DateTime? competence,
  }) async {
    final when = date ?? DateTime.utc(2026, 10, 5);
    await insertManualEntry(
      db,
      id: id,
      accountId: wallet,
      cents: cents,
      date: when,
      income: income,
      type: type,
      status: status,
      description: description ?? id,
    );
    if (number != null) {
      await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          installmentNumber: Value(number),
          installmentTotal: Value(total),
          competence: Value(YearMonth.of(competence!)),
        ),
      );
    }
    await people.replaceShares(id, [PersonShare(ana, share)]);
  }

  Future<void> history() async {
    await entry(
      'Mercado',
      cents: 12000,
      share: -4000,
      date: DateTime.utc(2026, 9, 10),
    );
    await entry(
      'Sofá',
      cents: 10000,
      share: -10000,
      date: DateTime.utc(2026, 8, 12),
      number: 3,
      total: 10,
      competence: DateTime.utc(2026, 10),
    );
    await entry(
      'Sofá 4',
      cents: 10000,
      share: -10000,
      date: DateTime.utc(2026, 8, 12),
      number: 4,
      total: 10,
      competence: DateTime.utc(2026, 11),
    );
    await entry(
      'Estorno Loja',
      cents: 1000,
      share: 1000,
      income: true,
      type: TransactionType.refund,
      date: DateTime.utc(2026, 10, 7),
    );
    await entry(
      'Pix recebido',
      cents: 2500,
      share: 2500,
      income: true,
      date: DateTime.utc(2026, 10, 8),
    );
    await entry(
      'Em conferência',
      cents: 900,
      share: -900,
      status: RecordStatus.staging,
    );
  }

  Future<Map<String, int>> owed() => owedNow(db);

  Future<PersonRow> row(String id) async => (await people.byId(id))!;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> open(
    WidgetTester tester, {
    String? id,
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
    final context = tester.element(find.byType(Scaffold).first);
    unawaited(GoRouter.of(context).push('/pessoas/${id ?? ana}'));
    await settle(tester);
  }

  Finder waive() => find.widgetWithText(TextButton, 'Não vou receber');

  Finder inDialog(Finder finder) =>
      find.descendant(of: find.byType(AlertDialog), matching: finder);

  Finder button(String label) =>
      inDialog(find.widgetWithText(TextButton, label));

  Finder snack(String text) =>
      find.descendant(of: find.byType(SnackBar), matching: find.text(text));

  testWidgets('R19.3 o saldo sai separado e as compras, estornos e pagamentos '
      'somam ele', (tester) async {
    await history();
    await open(tester);

    expect(find.text('Ana deve R\$\u00a0205,00'), findsOneWidget);
    expect(find.text('Até este mês: R\$\u00a0105,00'), findsOneWidget);
    expect(find.text('Em parcelas futuras: R\$\u00a0100,00'), findsOneWidget);
    expect(find.text('R\$\u00a040,00'), findsOneWidget);
    expect(find.text('R\$\u00a0100,00'), findsNWidgets(2));
    expect(find.text('-R\$\u00a010,00'), findsOneWidget);
    expect(find.text('-R\$\u00a025,00'), findsOneWidget);
    expect(find.text('Pagamento'), findsOneWidget);
    expect(find.text('Pix recebido'), findsNothing);
    expect(find.text('10/09/2026'), findsOneWidget);
    expect(find.text('12/08/2026 · 3/10 · Outubro'), findsOneWidget);
    expect(find.text('12/08/2026 · 4/10 · Novembro'), findsOneWidget);
    expect(find.text('07/10/2026 · Estorno'), findsOneWidget);
    expect(find.text('de R\$\u00a0120,00'), findsOneWidget);
    expect(find.text('Em conferência'), findsNothing);
    final order = [
      for (final t in [
        'Sofá 4',
        'Pagamento',
        'Estorno Loja',
        'Sofá',
        'Mercado',
      ])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect(order, [...order]..sort());
    await unmountApp(tester);
  });

  testWidgets('T15 sem parcela futura só há o saldo', (tester) async {
    await entry('Mercado', cents: 4000, share: -4000);
    await open(tester);

    expect(find.text('Ana deve R\$\u00a040,00'), findsOneWidget);
    expect(find.textContaining('parcelas futuras'), findsNothing);
    expect(find.textContaining('Até este mês'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 tocar num item abre o detalhe, e o item é um botão', (
    tester,
  ) async {
    await entry('Mercado', cents: 4000, share: -4000);
    final handle = tester.ensureSemantics();
    await open(tester);

    expect(
      tester.getSemantics(find.text('Mercado')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tap(tester, find.text('Mercado'));

    expect(find.byType(DetailScreen), findsOneWidget);
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('T15 id que não existe mostra o aviso', (tester) async {
    await open(tester, id: 'fantasma');

    expect(find.text('Pessoa não encontrada.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });

  testWidgets('T15 carregando e falha são estados diferentes', (tester) async {
    await pumpApp(
      tester,
      db,
      overrides: [
        personEntriesProvider.overrideWith(
          (ref, id) => StreamController<List<PersonEntry>>().stream,
        ),
      ],
    );
    final context = tester.element(find.byType(Scaffold).first);
    unawaited(GoRouter.of(context).push('/pessoas/$ana'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('Não consegui'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 falha ao ler diz que não conseguiu', (tester) async {
    await open(
      tester,
      overrides: [
        personEntriesProvider.overrideWith(
          (ref, id) => Stream.error(StateError('x')),
        ),
      ],
    );

    expect(
      find.text('Não consegui ler os dados desta pessoa.'),
      findsOneWidget,
    );
    expect(find.text('Pessoa não encontrada.'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 pessoa sem compra tem mensagem e não há o que perdoar', (
    tester,
  ) async {
    await open(tester);

    expect(find.textContaining('Nenhuma compra marcada'), findsOneWidget);
    expect(find.text('Ana não deve nada'), findsOneWidget);
    expect(waive(), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.8 com crédito não há o que perdoar', (tester) async {
    await entry('Pix', cents: 1000, share: 1000, income: true);
    await open(tester);

    expect(find.text('Ana tem R\$\u00a010,00 de crédito'), findsOneWidget);
    expect(waive(), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.8 a confirmação diz o valor inteiro, perdoa e desfaz', (
    tester,
  ) async {
    await history();
    await open(tester);

    await tap(tester, waive());
    expect(
      inDialog(
        find.textContaining(
          'deixa de cobrar R\$\u00a0205,00 de Ana, contando as parcelas futuras',
        ),
      ),
      findsOneWidget,
    );
    await tap(tester, button('Cancelar'));
    expect((await owed())[ana], 20500);

    await tap(tester, waive());
    await tap(tester, button('Não vou receber'));
    expect((await owed())[ana], 0);
    expect(find.text('Ana não deve nada'), findsOneWidget);
    expect(waive(), findsNothing);
    expect(snack('Você deixou de cobrar R\$\u00a0205,00'), findsOneWidget);

    await tap(tester, find.text('Desfazer'));
    expect((await owed())[ana], 20500);
    expect(find.text('Ana deve R\$\u00a0205,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.8 sem parcela futura a confirmação não fala delas', (
    tester,
  ) async {
    await entry('Mercado', cents: 4000, share: -4000);
    await open(tester);

    await tap(tester, waive());

    expect(inDialog(find.textContaining('R\$\u00a040,00')), findsOneWidget);
    expect(inDialog(find.textContaining('futuras')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.8 toque duplo pergunta e grava uma vez só', (tester) async {
    await entry('Mercado', cents: 4000, share: -4000);
    await open(tester);

    await tester.tap(waive());
    await tester.tap(waive(), warnIfMissed: false);
    await settle(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(button('Não vou receber'));
    await tester.tap(button('Não vou receber'), warnIfMissed: false);
    await settle(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Ana não deve nada'), findsOneWidget);
    expect(snack('Você deixou de cobrar R\$\u00a040,00'), findsOneWidget);
    await unmountApp(tester);
  });

  Future<void> breakWrites() => db.customStatement(
    'CREATE TRIGGER no_share_delete BEFORE DELETE ON transaction_shares '
    "BEGIN SELECT RAISE(ABORT, 'x'); END",
  );

  testWidgets('R19.8 falha ao perdoar avisa e mantém a dívida', (tester) async {
    await entry('Mercado', cents: 4000, share: -4000);
    await open(tester);
    await breakWrites();

    await tap(tester, waive());
    await tap(tester, button('Não vou receber'));

    expect(snack('Não consegui salvar.'), findsOneWidget);
    expect((await owed())[ana], 4000);
    await unmountApp(tester);
  });

  testWidgets('R19.8 falha ao desfazer avisa', (tester) async {
    await entry('Mercado', cents: 4000, share: -4000);
    await open(tester);
    await tap(tester, waive());
    await tap(tester, button('Não vou receber'));
    await breakWrites();
    await db.customStatement(
      'CREATE TRIGGER no_share_insert BEFORE INSERT ON transaction_shares '
      "BEGIN SELECT RAISE(ABORT, 'x'); END",
    );

    await tap(tester, find.text('Desfazer'));

    expect(snack('Não consegui desfazer.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.11 renomear para nome repetido diz o motivo sem fechar', (
    tester,
  ) async {
    await people.create(name: 'Bia', now: DateTime.utc(2026, 1, 2));
    await open(tester);
    await tap(tester, find.byTooltip('Renomear'));
    final field = find.byKey(const Key('rename-person-name'));

    await tester.enterText(field, ' BIA ');
    await tap(tester, button('Salvar'));
    expect(find.text('Já existe uma pessoa com esse nome.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(field, '  ');
    await tap(tester, button('Salvar'));
    expect(find.text('Escreva um nome.'), findsOneWidget);

    await tester.enterText(field, 'Ana Paula');
    await tap(tester, button('Salvar'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Ana Paula não deve nada'), findsOneWidget);
    expect((await row(ana)).name, 'Ana Paula');
    await unmountApp(tester);
  });

  testWidgets('R19.11 fechar o diálogo durante a gravação não fecha a tela', (
    tester,
  ) async {
    final gate = Completer<void>();
    final names = <String>[];
    await open(
      tester,
      overrides: [
        peopleServiceProvider.overrideWith(
          (ref) => _HeldRename(
            gate.future,
            names,
            people: ref.watch(peopleRepositoryProvider),
            transactions: ref.watch(transactionsRepositoryProvider),
            clock: ref.watch(clockProvider),
          ),
        ),
      ],
    );
    await tap(tester, find.byTooltip('Renomear'));
    await tester.tap(button('Salvar'));
    await tester.tap(button('Salvar'));
    await tester.tap(button('Cancelar'));
    await tester.pump();

    gate.complete();
    await settle(tester);

    expect(names, ['Ana']);
    expect(find.byTooltip('Renomear'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T15 toque duplo em Arquivar grava uma vez só', (tester) async {
    final gate = Completer<void>();
    final calls = <String>[];
    await open(
      tester,
      overrides: [
        peopleServiceProvider.overrideWith(
          (ref) => _HeldArchive(
            gate.future,
            calls,
            people: ref.watch(peopleRepositoryProvider),
            transactions: ref.watch(transactionsRepositoryProvider),
            clock: ref.watch(clockProvider),
          ),
        ),
      ],
    );

    await tap(tester, find.byTooltip('Arquivar'));
    await tap(tester, find.byTooltip('Arquivar'));
    gate.complete();
    await settle(tester);

    expect(calls, [ana]);
    await unmountApp(tester);
  });

  testWidgets('R19.11 arquivar quem deve avisa o valor, não perde a dívida e '
      'volta a ativar', (tester) async {
    await history();
    await open(tester);

    await tap(tester, find.byTooltip('Arquivar'));
    expect(
      inDialog(find.textContaining('Ana deve R\$\u00a0205,00')),
      findsOneWidget,
    );
    expect((await row(ana)).archived, isFalse);
    await tap(tester, button('Cancelar'));
    expect((await row(ana)).archived, isFalse);

    await tap(tester, find.byTooltip('Arquivar'));
    await tester.tap(button('Arquivar'));
    await tester.tap(button('Arquivar'), warnIfMissed: false);
    await settle(tester);
    expect((await row(ana)).archived, isTrue);
    expect((await owed())[ana], 20500);
    expect(find.text('Arquivada'), findsOneWidget);
    expect(find.text('Ana deve R\$\u00a0205,00'), findsOneWidget);

    await tap(tester, find.byTooltip('Reativar'));
    expect((await row(ana)).archived, isFalse);
    expect(find.text('Arquivada'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 arquivar quem não deve não pergunta e tem "Desfazer"', (
    tester,
  ) async {
    await open(tester);

    await tap(tester, find.byTooltip('Arquivar'));
    expect(find.byType(AlertDialog), findsNothing);
    expect((await row(ana)).archived, isTrue);

    await tap(tester, find.text('Desfazer'));
    expect((await row(ana)).archived, isFalse);
    await unmountApp(tester);
  });

  testWidgets('R13.5 o modo discreto esconde os valores, também nos diálogos', (
    tester,
  ) async {
    await history();
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    final handle = tester.ensureSemantics();
    await open(tester);
    final digits = RegExp(r'\d,\d{2}');

    expect(find.textContaining(digits), findsNothing);
    expect(find.bySemanticsLabel(digits), findsNothing);
    await tap(tester, waive());
    expect(inDialog(find.textContaining('R\$\u00a0••••')), findsOneWidget);
    expect(find.textContaining(digits), findsNothing);
    await tap(tester, button('Não vou receber'));
    expect(find.textContaining(digits), findsNothing);
    await tap(tester, find.text('Desfazer'));
    await tap(tester, find.byTooltip('Arquivar'));
    expect(find.textContaining(digits), findsNothing);
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('T15 voltar à lista mostra o que mudou na pessoa', (
    tester,
  ) async {
    await entry('Mercado', cents: 4000, share: -4000);
    await pumpApp(tester, db);
    await tap(tester, find.text('Ajustes').last);
    await tap(tester, find.text('Pessoas'));
    await tap(tester, find.text('Ana deve R\$\u00a040,00'));
    await tap(tester, waive());
    await tap(tester, button('Não vou receber'));

    await tap(tester, find.byType(BackButton));

    expect(find.text('Ana não deve nada'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });

  int shownCents(WidgetTester tester, Finder tile) {
    final value = tester
        .widgetList<Text>(
          find.descendant(of: tile, matching: find.byType(Text)),
        )
        .map((t) => t.data!)
        .firstWhere((t) => RegExp(r'^-?R\$').hasMatch(t));
    return int.parse(value.replaceAll(RegExp(r'[^\d-]'), ''));
  }

  testWidgets('R19.3 conciliado e transferência própria ficam fora e os itens '
      'somam o saldo', (tester) async {
    await history();
    await entry('Manual unido', cents: 700, share: -700);
    await entry('Entre contas', cents: 800, share: -800);
    await (db.update(
      db.transactions,
    )..where((t) => t.id.equals('Manual unido'))).write(
      const TransactionsCompanion(
        reconciliationStatus: Value(ReconciliationStatus.reconciled),
      ),
    );
    await (db.update(db.transactions)
          ..where((t) => t.id.equals('Entre contas')))
        .write(const TransactionsCompanion(ownTransfer: Value(true)));
    await open(tester);

    expect(find.text('Manual unido'), findsNothing);
    expect(find.text('Entre contas'), findsNothing);
    final tiles = find.byType(PersonEntryTile);
    expect(tiles, findsNWidgets(5));
    final total = [
      for (var i = 0; i < 5; i++) shownCents(tester, tiles.at(i)),
    ].reduce((a, b) => a + b);
    expect(total, 20500);
    expect(find.text('Ana deve R\$\u00a0205,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T15 o apoio do valor cheio vai sem sinal, também no estorno', (
    tester,
  ) async {
    await entry(
      'Estorno Loja',
      cents: 3000,
      share: 1000,
      income: true,
      type: TransactionType.refund,
    );
    await open(tester);

    expect(find.text('de R\$\u00a030,00'), findsOneWidget);
    expect(find.textContaining('+R\$'), findsNothing);
    await unmountApp(tester);
  });

  for (final (credit, debt, label) in [
    (200, 200, 'zero'),
    (300, 100, 'negativo'),
  ]) {
    testWidgets('R19.8 com saldo total $label não há "Não vou receber", mas '
        'arquivar avisa a dívida futura', (tester) async {
      await entry('Pix', cents: credit, share: credit, income: true);
      await entry(
        'Parcela',
        cents: debt,
        share: -debt,
        number: 2,
        total: 2,
        competence: DateTime.utc(2026, 11),
      );
      await open(tester);

      expect(waive(), findsNothing);
      await tap(tester, find.byTooltip('Arquivar'));
      expect(
        inDialog(
          find.textContaining(
            'deve R\$\u00a0${formatCents(debt)} em parcelas futuras',
          ),
        ),
        findsOneWidget,
      );
      await unmountApp(tester);
    });
  }

  testWidgets(
    'R19.3 na virada do mês a tela aberta recalcula ao retomar o app',
    (tester) async {
      await history();
      var now = testToday;
      await open(tester, clock: () => now);
      expect(find.text('Em parcelas futuras: R\$\u00a0100,00'), findsOneWidget);

      await background(
        tester,
        whileAway: () async => now = DateTime.utc(2026, 11, 2, 12),
      );

      expect(find.text('Ana deve R\$\u00a0205,00'), findsOneWidget);
      expect(find.textContaining('parcelas futuras'), findsNothing);
      await unmountApp(tester);
    },
  );

  Future<void> breakPeople() => db.customStatement(
    'CREATE TRIGGER no_people_update BEFORE UPDATE ON people '
    "BEGIN SELECT RAISE(ABORT, 'x'); END",
  );

  testWidgets('T15 falha ao arquivar avisa e não arquiva', (tester) async {
    await open(tester);
    await breakPeople();

    await tap(tester, find.byTooltip('Arquivar'));

    expect(snack('Não consegui arquivar.'), findsOneWidget);
    expect((await row(ana)).archived, isFalse);
    await unmountApp(tester);
  });

  testWidgets('T15 falha ao reativar avisa e segue arquivada', (tester) async {
    await people.archive(ana);
    await open(tester);
    await breakPeople();

    await tap(tester, find.byTooltip('Reativar'));

    expect(snack('Não consegui reativar.'), findsOneWidget);
    expect((await row(ana)).archived, isTrue);
    await unmountApp(tester);
  });

  testWidgets('R19.11 falha ao gravar o nome avisa no diálogo', (tester) async {
    await open(tester);
    await breakPeople();
    await tap(tester, find.byTooltip('Renomear'));

    await tester.enterText(
      find.byKey(const Key('rename-person-name')),
      'Ana Paula',
    );
    await tap(tester, button('Salvar'));

    expect(inDialog(find.text('Não consegui renomear.')), findsOneWidget);
    expect((await row(ana)).name, 'Ana');
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T15 nome e valor se leem em 320 dp a ${scale}x', (
      tester,
    ) async {
      await entry(
        'x',
        cents: 123400,
        share: -123400,
        description: 'Maria Eduarda Presentes',
      );
      await people.rename(ana, 'Maria Eduarda');
      await open(tester, width: 320, scale: scale);

      expect(tester.takeException(), isNull);
      for (final (label, units) in [
        ('Maria Eduarda Presentes', <String>[]),
        ('R\$\u00a01.234,00', ['R\$\u00a01.234,00']),
        (
          'Maria Eduarda deve R\$\u00a01.234,00',
          ['Maria Eduarda', 'R\$\u00a01.234,00'],
        ),
      ]) {
        expectWholeWords(tester, find.text(label), label, inOneLine: units);
      }
      await tap(tester, waive());
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }
}

class _HeldRename extends PeopleService {
  _HeldRename(
    this.gate,
    this.names, {
    required super.people,
    required super.transactions,
    required super.clock,
  });

  final Future<void> gate;
  final List<String> names;

  @override
  Future<void> rename(String id, String name) async {
    names.add(name);
    await gate;
  }
}

class _HeldArchive extends PeopleService {
  _HeldArchive(
    this.gate,
    this.calls, {
    required super.people,
    required super.transactions,
    required super.clock,
  });

  final Future<void> gate;
  final List<String> calls;

  @override
  Future<void> archive(String id) async {
    calls.add(id);
    await gate;
  }
}
