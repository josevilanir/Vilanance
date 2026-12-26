import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/data/people_repository.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String wallet;

  setUp(() async {
    db = openTestDatabase();
    final people = PeopleRepository(db);
    wallet = await AccountsRepository(db).create(
      name: 'Carteira',
      institution: Institution.other,
      kind: AccountKind.wallet,
      now: DateTime.utc(2026),
    );
    final ana = await people.create(name: 'Ana', now: DateTime.utc(2026));
    final categories = await CategoriesRepository(db).systemIds();
    for (final (description, cents, share) in [
      ('Jantar', 123456, 100000),
      ('Presente', 9000, 9000),
      ('Padaria', 3000, 0),
    ]) {
      await insertManualEntry(
        db,
        id: description,
        description: description,
        accountId: wallet,
        cents: cents,
        date: DateTime.utc(2026, 10, 12),
        categoryId: categories[SystemCategory.leisure],
      );
      if (share > 0) {
        await people.replaceShares(description, [PersonShare(ana, -share)]);
      }
    }
  });

  final panel = find.byKey(const Key('category-entries'));

  Finder line(String id) => find.byKey(ValueKey(('category-entry', id)));

  Finder inLine(String id, String text) =>
      find.descendant(of: line(id), matching: find.text(text));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> open(
    WidgetTester tester, {
    double width = 412,
    double scale = 1,
    bool discreet = false,
  }) async {
    await pumpApp(tester, db);
    tester.view.physicalSize = Size(width * 3, 2400 * 3);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    if (discreet) await tap(tester, find.byTooltip('Ocultar valores'));
    await tap(
      tester,
      find.descendant(
        of: find.byKey(const Key('category-breakdown')),
        matching: find.text('Lazer'),
      ),
    );
  }

  testWidgets('R19.2 T13 a linha mostra a parte da dona e o valor cheio, e as '
      'linhas somam a categoria', (tester) async {
    await open(tester);

    expect(inLine('Jantar', r'-R$ 234,56'), findsOneWidget);
    expect(inLine('Jantar', r'de R$ 1.234,56'), findsOneWidget);
    expect(inLine('Padaria', r'-R$ 30,00'), findsOneWidget);
    expect(
      find.descendant(
        of: line('Padaria'),
        matching: find.textContaining('de R'),
      ),
      findsNothing,
    );
    expect(line('Presente'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('category-total'))).data,
      r'R$ 264,56',
    );
    await unmountApp(tester);
  });

  testWidgets('R19.2 T13 o leitor de tela diz a parte e o valor cheio', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester);

    final label = tester.getSemantics(line('Jantar')).label;
    expect(label, contains(r'-R$ 234,56'));
    expect(label, contains(r'de R$ 1.234,56'));
    expect(tester.getSemantics(line('Padaria')).label, isNot(contains('de R')));
    handle.dispose();
    await unmountApp(tester);
  });

  testWidgets('R13.5 T13 o modo discreto esconde a parte e o valor cheio', (
    tester,
  ) async {
    await open(tester, discreet: true);

    expect(panel, findsOneWidget);
    expect(find.textContaining(RegExp(r'R\$ ?\d')), findsNothing);
    expect(inLine('Jantar', r'de R$ ••••'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.7 T13 estorno dividido leva sinal nos dois valores e as '
      'linhas somam a categoria', (tester) async {
    final people = PeopleRepository(db);
    final categories = await CategoriesRepository(db).systemIds();
    await insertManualEntry(
      db,
      id: 'Estorno',
      description: 'Estorno',
      accountId: wallet,
      cents: 3000,
      income: true,
      type: TransactionType.refund,
      date: DateTime.utc(2026, 10, 12),
      categoryId: categories[SystemCategory.leisure],
    );
    final ana = (await people.all()).single.id;
    await people.replaceShares('Estorno', [PersonShare(ana, 2000)]);
    await open(tester);

    expect(inLine('Estorno', r'+R$ 10,00'), findsOneWidget);
    expect(inLine('Estorno', r'de +R$ 30,00'), findsOneWidget);
    expect(
      tester.getSemantics(line('Estorno')).label,
      contains(r'de +R$ 30,00'),
    );
    final shown = [
      for (final t in tester.widgetList<Text>(
        find.descendant(
          of: panel,
          matching: find.textContaining(RegExp(r'^[+-]R\$')),
        ),
      ))
        int.parse(t.data!.replaceAll(RegExp(r'[^\d-]|\+'), '')),
    ];
    expect(shown.fold(0, (sum, cents) => sum + cents), -25456);
    expect(
      tester.widget<Text>(find.byKey(const Key('category-total'))).data,
      r'R$ 254,56',
    );
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('R19.2 T13 em 320 dp a $scale nome e valores se leem', (
      tester,
    ) async {
      await open(tester, width: 320, scale: scale);

      expect(tester.takeException(), isNull);
      for (final text in ['Jantar', r'-R$ 234,56', r'de R$ 1.234,56']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: inLine('Jantar', text),
            matching: find.byType(RichText),
          ),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        );
        expect(boxes.map((b) => b.top).toSet(), hasLength(1), reason: text);
        expect(
          tester.getRect(inLine('Jantar', text)).right,
          lessThanOrEqualTo(320),
          reason: text,
        );
      }
      await unmountApp(tester);
    });
  }
}
