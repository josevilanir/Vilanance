import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/application/people_providers.dart';
import 'package:vilanance/people/application/people_service.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/theme/components.dart';
import 'package:vilanance/theme/tokens.dart';
import 'package:vilanance/transactions/application/transaction_filter.dart';
import 'package:vilanance/transactions/application/transactions_list_providers.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';
import 'package:vilanance/transactions/presentation/list/result_strip.dart';
import 'package:vilanance/transactions/presentation/list/transaction_tile.dart';
import 'package:vilanance/transactions/presentation/list/transactions_screen.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';

class _CountingPeople extends PeopleRepository {
  _CountingPeople(super.db);

  int allShares = 0;
  int singleShares = 0;

  @override
  Stream<List<ShareEntry>> watchShareEntries() {
    allShares++;
    return super.watchShareEntries();
  }

  @override
  Stream<List<PersonShare>> watchSharesOf(String transactionId) {
    singleShares++;
    return super.watchSharesOf(transactionId);
  }
}

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late PeopleRepository people;
  late String wallet;
  late String ana;
  late String bia;

  Future<void> insert(
    String description,
    int cents, {
    Map<String, int> shares = const {},
    bool income = false,
  }) async {
    final categories = await CategoriesRepository(db).systemIds();
    await insertManualEntry(
      db,
      id: description,
      description: description,
      accountId: wallet,
      cents: cents,
      income: income,
      date: DateTime.utc(2026, 10, 12),
      categoryId: income ? null : categories[SystemCategory.leisure],
    );
    if (shares.isEmpty) return;
    await people.replaceShares(description, [
      for (final s in shares.entries)
        PersonShare(s.key, income ? s.value : -s.value),
    ]);
  }

  setUp(() async {
    db = openTestDatabase();
    people = PeopleRepository(db);
    wallet = await AccountsRepository(db).create(
      name: 'Carteira',
      institution: Institution.other,
      kind: AccountKind.wallet,
      now: DateTime.utc(2026),
    );
    ana = await people.create(name: 'Ana', now: DateTime.utc(2026));
    bia = await people.create(name: 'Bia', now: DateTime.utc(2026, 2));
  });

  Future<void> seed() async {
    await insert('Jantar', 12000, shares: {ana: 8000});
    await insert('Presente', 9000, shares: {ana: 9000});
    await insert('Pix da Ana', 5000, shares: {ana: 5000}, income: true);
    await insert('Padaria', 3000);
  }

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Extrato').last);
    await settle(tester);
  }

  Future<void> refund(int cents, Map<String, int> shares) async {
    final categories = await CategoriesRepository(db).systemIds();
    await insertManualEntry(
      db,
      id: 'Estorno',
      description: 'Estorno',
      accountId: wallet,
      cents: cents,
      income: true,
      type: TransactionType.refund,
      date: DateTime.utc(2026, 10, 12),
      categoryId: categories[SystemCategory.leisure],
    );
    await people.replaceShares('Estorno', [
      for (final s in shares.entries) PersonShare(s.key, s.value),
    ]);
  }

  Future<void> openWith(WidgetTester tester, List<Override> overrides) async {
    await pumpApp(tester, db, overrides: overrides);
    await tester.tap(find.text('Extrato').last);
    await settle(tester);
  }

  int centsOf(String text) {
    final digits = int.parse(text.replaceAll(RegExp(r'\D'), ''));
    return text.startsWith('-') ? -digits : digits;
  }

  List<int> moneyIn(WidgetTester tester, Finder of) => [
    for (final t in tester.widgetList<Text>(
      find.descendant(
        of: of,
        matching: find.textContaining(RegExp(r'^[+-]?R\$')),
      ),
    ))
      centsOf(t.data!),
  ];

  int stripCents(WidgetTester tester) => centsOf(
    tester
        .widget<Text>(
          find.descendant(
            of: find.byType(ResultStrip),
            matching: find.textContaining('gastos'),
          ),
        )
        .data!
        .split('gastos')
        .last,
  );

  Finder tile(String description) =>
      find.widgetWithText(TransactionTile, description);

  Finder inTile(String description, String text) =>
      find.descendant(of: tile(description), matching: find.text(text));

  Text textIn(WidgetTester tester, String description, String text) =>
      tester.widget<Text>(inTile(description, text));

  testWidgets('R19.2 T03 linha dividida destaca a parte da dona e apoia com o '
      'valor cheio', (tester) async {
    await seed();
    await open(tester);

    expect(inTile('Jantar', r'-R$ 40,00'), findsOneWidget);
    expect(inTile('Jantar', r'de R$ 120,00'), findsOneWidget);
    expect(inTile('Jantar', r'-R$ 120,00'), findsNothing);
    expect(inTile('Jantar', 'Dividida com Ana'), findsOneWidget);
    expect(
      textIn(tester, 'Jantar', r'-R$ 40,00').style!.fontSize,
      greaterThan(textIn(tester, 'Jantar', r'de R$ 120,00').style!.fontSize!),
    );
    await unmountApp(tester);
  });

  testWidgets('R19.2 T03 compra inteira de outra pessoa fica no Extrato com '
      'zero, o valor cheio e de quem é', (tester) async {
    await seed();
    await open(tester);

    expect(inTile('Presente', r'R$ 0,00'), findsOneWidget);
    expect(inTile('Presente', r'de R$ 90,00'), findsOneWidget);
    expect(inTile('Presente', 'De Ana'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets(
    'R19.4 T03 Pix ligado a uma pessoa segue em Entradas, com zero em '
    'cor neutra',
    (tester) async {
      await seed();
      await insert('Salário', 100000, income: true);
      await open(tester);

      await tester.tap(find.byKey(const Key('kind-pill')));
      await settle(tester);
      await tester.tap(find.text('Entradas').first);
      await settle(tester);

      expect(inTile('Pix da Ana', r'R$ 0,00'), findsOneWidget);
      expect(inTile('Pix da Ana', r'de +R$ 50,00'), findsOneWidget);
      expect(inTile('Pix da Ana', 'De Ana'), findsOneWidget);
      expect(
        textIn(tester, 'Pix da Ana', r'R$ 0,00').style!.color,
        isNot(textIn(tester, 'Salário', r'+R$ 1.000,00').style!.color),
      );
      expect(
        textIn(tester, 'Pix da Ana', r'R$ 0,00').style!.color,
        textIn(tester, 'Pix da Ana', r'de +R$ 50,00').style!.color,
      );
      await unmountApp(tester);
    },
  );

  testWidgets('R19.2 T03 as linhas somam o total do dia e o da faixa', (
    tester,
  ) async {
    await seed();
    await open(tester);

    expect(inTile('Padaria', r'-R$ 30,00'), findsOneWidget);
    expect(find.text(r'-R$ 70,00'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ResultStrip),
        matching: find.text(r'4 lançamentos · gastos R$ 70,00'),
      ),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('T03 linha sem partes continua só com o valor', (tester) async {
    await seed();
    await open(tester);

    final texts = find.descendant(
      of: tile('Padaria'),
      matching: find.byType(Text),
    );
    expect(texts, findsNWidgets(3));
    await unmountApp(tester);
  });

  testWidgets('R19.1 T03 diz com quem a compra está dividida', (tester) async {
    final caio = await people.create(name: 'Caio', now: DateTime.utc(2026, 3));
    await insert('Dupla', 9000, shares: {ana: 3000, bia: 3000});
    await insert('Trio', 8000, shares: {ana: 2000, bia: 2000, caio: 2000});
    await open(tester);

    expect(inTile('Dupla', 'Dividida com Ana e Bia'), findsOneWidget);
    expect(inTile('Trio', 'Dividida com 3 pessoas'), findsOneWidget);

    await people.rename(ana, 'Ana Lúcia');
    await settle(tester);
    expect(inTile('Dupla', 'Dividida com Ana Lúcia e Bia'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.2 T03 usa um só stream de partes para a lista toda', (
    tester,
  ) async {
    await seed();
    final counting = _CountingPeople(db);
    await pumpApp(
      tester,
      db,
      overrides: [peopleRepositoryProvider.overrideWithValue(counting)],
    );
    final openedByHome = counting.allShares;
    await tester.tap(find.text('Extrato').last);
    await settle(tester);

    expect(inTile('Jantar', 'Dividida com Ana'), findsOneWidget);
    expect(counting.allShares - openedByHome, 1);
    expect(counting.singleShares, 0);
    await unmountApp(tester);
  });

  testWidgets('R19.2 T03 o leitor de tela diz a parte e o valor cheio', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await seed();
    await open(tester);

    final label = tester.getSemantics(find.text('Jantar')).label;
    expect(label, contains(r'-R$ 40,00'));
    expect(label, contains(r'de R$ 120,00'));
    expect(label, contains('Dividida com Ana'));
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('R13.5 T03 o modo discreto esconde a parte e o valor cheio', (
    tester,
  ) async {
    await seed();
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await open(tester);

    expect(find.textContaining(RegExp(r'R\$ ?\d')), findsNothing);
    expect(inTile('Jantar', r'R$ ••••'), findsOneWidget);
    expect(inTile('Jantar', r'de R$ ••••'), findsOneWidget);
    expect(inTile('Jantar', 'Dividida com Ana'), findsOneWidget);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('R19.2 T03 em 320 dp a $scale nome e valores se leem', (
      tester,
    ) async {
      final long = await people.create(
        name: 'Fernanda',
        now: DateTime.utc(2026, 4),
      );
      await insert('Mercado', 123456, shares: {long: 100000});
      await open(tester);
      tester.view.physicalSize = const Size(320 * 3, 2400 * 3);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);

      expect(tester.takeException(), isNull);
      for (final text in [
        'Mercado',
        'Dividida com Fernanda',
        r'-R$ 234,56',
        r'de R$ 1.234,56',
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: inTile('Mercado', text),
            matching: find.byType(RichText),
          ),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        final isValue = text.contains(r'R$');
        for (final word in isValue ? [text] : text.split(' ')) {
          final start = text.indexOf(word);
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + word.length),
          );
          expect(boxes.map((b) => b.top).toSet(), hasLength(1), reason: word);
        }
        expect(
          tester.getRect(inTile('Mercado', text)).right,
          lessThanOrEqualTo(320),
          reason: text,
        );
      }
      await unmountApp(tester);
    });
  }

  testWidgets('R19.7 T03 estorno dividido leva sinal nos dois valores e abate '
      'só a parte da dona no dia', (tester) async {
    await seed();
    await refund(3000, {ana: 2000});
    await open(tester);

    expect(inTile('Estorno', r'+R$ 10,00'), findsOneWidget);
    expect(inTile('Estorno', r'de +R$ 30,00'), findsOneWidget);
    expect(inTile('Estorno', 'Dividida com Ana'), findsOneWidget);
    expect(
      textIn(tester, 'Estorno', r'+R$ 10,00').style!.color,
      tester.element(tile('Estorno')).colors.positive,
    );
    expect(find.text(r'-R$ 60,00'), findsOneWidget);
    expect(stripCents(tester), 6000);
    await unmountApp(tester);
  });

  testWidgets('R19.7 T03 estorno todo de outra pessoa não se confunde com '
      'compra', (tester) async {
    await seed();
    await refund(9000, {ana: 9000});
    await open(tester);

    expect(inTile('Estorno', r'R$ 0,00'), findsOneWidget);
    expect(inTile('Estorno', r'de +R$ 90,00'), findsOneWidget);
    expect(inTile('Presente', r'de R$ 90,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.2 T03 as linhas exibidas somam os totais dos dias e da '
      'faixa', (tester) async {
    await seed();
    await refund(3000, {ana: 2000});
    await insertManualEntry(
      db,
      id: 'Cinema',
      description: 'Cinema',
      accountId: wallet,
      cents: 7000,
      date: DateTime.utc(2026, 10, 10),
    );
    await people.replaceShares('Cinema', [PersonShare(bia, -2500)]);
    await open(tester);

    final rows = find.byType(TransactionTile);
    expect(rows, findsNWidgets(6));
    final shown = [
      for (var i = 0; i < 6; i++) moneyIn(tester, rows.at(i)).single,
    ];
    final days = moneyIn(tester, find.byType(Overline));
    expect(days, hasLength(2));
    final total = shown.fold(0, (sum, cents) => sum + cents);
    expect(total, -10500);
    expect(days.fold(0, (sum, cents) => sum + cents), total);
    expect(stripCents(tester), -total);
    await unmountApp(tester);
  });

  testWidgets('R19.8 T03 valor perdoado volta para a parte da dona', (
    tester,
  ) async {
    await insert('Jantar', 12000, shares: {ana: 8000});
    await insert('Pix da Ana', 5000, shares: {ana: 5000}, income: true);
    await open(tester);
    expect(inTile('Jantar', r'-R$ 40,00'), findsOneWidget);

    await PeopleService(
      people: people,
      transactions: TransactionsRepository(db),
      clock: () => testToday,
    ).waive(ana);
    await settle(tester);

    expect(inTile('Jantar', r'-R$ 70,00'), findsOneWidget);
    expect(inTile('Jantar', r'de R$ 120,00'), findsOneWidget);
    expect(find.text(r'-R$ 70,00'), findsNWidgets(2));
    expect(stripCents(tester), 7000);
    await unmountApp(tester);
  });

  testWidgets('R11.6 T03 manual conciliado com partes aparece e não soma', (
    tester,
  ) async {
    await insertManualEntry(
      db,
      id: 'Cinema à mão',
      description: 'Cinema à mão',
      accountId: wallet,
      cents: 12000,
      date: DateTime.utc(2026, 10, 12),
      reconciliation: ReconciliationStatus.reconciled,
    );
    await people.replaceShares('Cinema à mão', [PersonShare(ana, -8000)]);
    await insert('Padaria', 3000);
    await open(tester);
    ProviderScope.containerOf(tester.element(find.byType(TransactionsScreen)))
        .read(transactionFilterProvider.notifier)
        .setReconciliation(ReconciliationFilter.reconciled);
    await settle(tester);

    expect(inTile('Cinema à mão', r'-R$ 40,00'), findsOneWidget);
    expect(inTile('Cinema à mão', r'de R$ 120,00'), findsOneWidget);
    expect(inTile('Cinema à mão', 'Dividida com Ana'), findsOneWidget);
    expect(moneyIn(tester, find.byType(Overline)), [0]);
    expect(stripCents(tester), 0);
    await unmountApp(tester);
  });

  testWidgets(
    'R19.2 T03 a linha acompanha a troca e a remoção das partes com a '
    'tela aberta',
    (tester) async {
      await seed();
      await open(tester);
      expect(inTile('Jantar', 'Dividida com Ana'), findsOneWidget);

      await people.replaceShares('Jantar', [PersonShare(bia, -9000)]);
      await settle(tester);
      expect(inTile('Jantar', 'Dividida com Bia'), findsOneWidget);
      expect(inTile('Jantar', 'Dividida com Ana'), findsNothing);
      expect(inTile('Jantar', r'-R$ 30,00'), findsOneWidget);

      await people.removeShares({'Jantar'});
      await settle(tester);
      expect(inTile('Jantar', 'Dividida com Bia'), findsNothing);
      expect(inTile('Jantar', r'-R$ 120,00'), findsOneWidget);
      expect(inTile('Jantar', r'de R$ 120,00'), findsNothing);
      await unmountApp(tester);
    },
  );

  for (final (what, override) in <(String, Override)>[
    (
      'das partes',
      sharesByTransactionProvider.overrideWith(
        (ref) => Stream.error(StateError('falhou')),
      ),
    ),
    (
      'dos nomes',
      allPeopleProvider.overrideWith(
        (ref) => Stream.error(StateError('falhou')),
      ),
    ),
  ]) {
    testWidgets('R19.2 T03 falha na leitura $what mostra rótulo neutro', (
      tester,
    ) async {
      await seed();
      await openWith(tester, [override]);

      expect(inTile('Jantar', 'Com outra pessoa'), findsOneWidget);
      expect(inTile('Presente', 'Com outra pessoa'), findsOneWidget);
      expect(inTile('Padaria', 'Com outra pessoa'), findsNothing);
      expect(inTile('Jantar', r'-R$ 40,00'), findsOneWidget);
      await unmountApp(tester);
    });
  }

  for (final (what, override) in <(String, Override)>[
    (
      'das partes',
      sharesByTransactionProvider.overrideWith(
        (ref) => StreamController<Map<String, List<PersonShare>>>().stream,
      ),
    ),
    (
      'dos nomes',
      allPeopleProvider.overrideWith(
        (ref) => StreamController<List<PersonRow>>().stream,
      ),
    ),
  ]) {
    testWidgets('R19.2 T03 carregando a leitura $what não mostra rótulo', (
      tester,
    ) async {
      await seed();
      await openWith(tester, [override]);

      final texts = find.descendant(
        of: tile('Jantar'),
        matching: find.byType(Text),
      );
      expect(texts, findsNWidgets(4));
      expect(inTile('Jantar', r'de R$ 120,00'), findsOneWidget);
      await unmountApp(tester);
    });
  }

  testWidgets('R19.2 T03 a linha dividida continua no TransactionsScreen após '
      'voltar de outra aba', (tester) async {
    await seed();
    await open(tester);
    await tester.tap(find.text('Início').last);
    await settle(tester);
    await people.replaceShares('Jantar', [PersonShare(ana, -2000)]);
    await settle(tester);
    await tester.tap(find.text('Extrato').last);
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(inTile('Jantar', r'-R$ 100,00'), findsOneWidget);
    await unmountApp(tester);
  });
}
