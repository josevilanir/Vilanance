import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/analysis/presentation/analysis_screen.dart';
import 'package:vilanance/analysis/presentation/category_bars.dart';
import 'package:vilanance/analysis/presentation/limit_drag_parts.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/home/presentation/home_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/shell/routes.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';

class _CrashOnBudget extends QueryInterceptor {
  int? amountCents;

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (amountCents != null &&
        statement.contains('budgets') &&
        args.contains(amountCents)) {
      throw StateError('falha de R\$ $amountCents');
    }
    return super.runInsert(executor, statement, args);
  }
}

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String card;
  late Map<SystemCategory, String> cat;
  late _CrashOnBudget crash;

  Future<void> insert(
    String description,
    int cents,
    SystemCategory category, {
    TransactionType type = TransactionType.purchase,
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: description,
          accountId: card,
          origin: TransactionOrigin.imported,
          purchaseDate: DateTime.utc(2026, 10, 12),
          competence: YearMonth(2026, 10),
          cleanDescription: description,
          amountCents: cents,
          type: type,
          categoryId: Value(cat[category]),
          recordStatus: RecordStatus.confirmed,
          createdAt: testToday,
        ),
      );

  Future<void> budget(
    SystemCategory category, {
    int? cents,
    int? points,
    int month = 1,
  }) => BudgetsRepository(db).insert(
    Budget(
      id: 'teto-${category.name}',
      categoryId: cat[category]!,
      kind: points == null
          ? BudgetKind.fixedAmount
          : BudgetKind.percentOfIncome,
      amountCents: cents,
      basisPoints: points,
      validFrom: YearMonth(2026, month),
    ),
  );

  Future<Budget?> stored(SystemCategory category, [int month = 10]) async =>
      activeBudget(
        cat[category]!,
        YearMonth(2026, month),
        await BudgetsRepository(db).all(),
      );

  Future<List<(int?, int?)>> writes() async {
    final rows = await db
        .customSelect('SELECT amount, points FROM writes')
        .get();
    return [
      for (final r in rows) (r.read<int?>('amount'), r.read<int?>('points')),
    ];
  }

  Future<void> failOn(int cents) => db.customStatement(
    'CREATE TRIGGER fail_$cents BEFORE INSERT ON budgets '
    'WHEN NEW.amount_cents = $cents '
    "BEGIN SELECT RAISE(ABORT, 'boom'); END",
  );

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    crash = _CrashOnBudget();
    db = AppDatabase(NativeDatabase.memory().interceptWith(crash));
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026),
    );
    cat = await CategoriesRepository(db).systemIds();
    await insert('Pizza', -16250, SystemCategory.restaurants);
    await insert('Cinema', -8000, SystemCategory.leisure);
    await budget(SystemCategory.restaurants, cents: 40000);
    await budget(SystemCategory.leisure, points: 1000);
    await db.customStatement(
      'CREATE TABLE writes(amount INTEGER, points INTEGER)',
    );
    await db.customStatement(
      'CREATE TRIGGER count_writes AFTER INSERT ON budgets BEGIN '
      'INSERT INTO writes VALUES (NEW.amount_cents, NEW.basis_points); END',
    );
  });

  Future<void> income([int cents = 456789, String name = 'Salário']) =>
      insert(name, cents, SystemCategory.salary, type: TransactionType.income);

  List<Object?> haptics(WidgetTester tester) {
    final calls = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return calls;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> open(
    WidgetTester tester, {
    double width = 412,
    double height = 1600,
    double scale = 1,
    DateTime Function()? clock,
    LedgerSide side = LedgerSide.expense,
  }) async {
    await pumpApp(tester, db, clock: clock);
    tester.view.physicalSize = Size(width * 3, height * 3);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    unawaited(
      tester.element(find.byType(HomeScreen)).push(Routes.analysisOf(side)),
    );
    await settle(tester);
  }

  final adjust = find.byKey(const Key('adjust-limits'));

  Future<void> adjusting(
    WidgetTester tester, {
    double width = 412,
    double height = 1600,
    double scale = 1,
    DateTime Function()? clock,
  }) async {
    await open(
      tester,
      width: width,
      height: height,
      scale: scale,
      clock: clock,
    );
    await tap(tester, adjust);
  }

  Finder part(String name, SystemCategory category) =>
      find.byKey(ValueKey(('limit-$name', cat[category]!)));

  Finder handle(SystemCategory c) => part('handle', c);

  String valueText(WidgetTester tester, SystemCategory c) => tester
      .widget<Text>(
        find.descendant(of: part('value', c), matching: find.byType(Text)),
      )
      .data!;

  String? bubbleText(WidgetTester tester, SystemCategory c) {
    final bubble = part('bubble', c);
    if (bubble.evaluate().isEmpty) return null;
    return tester
        .widget<Text>(find.descendant(of: bubble, matching: find.byType(Text)))
        .data;
  }

  double pixels(WidgetTester tester, SystemCategory c, int cents, int scale) =>
      (tester.getSize(part('bar', c)).width - 48) * cents / scale;

  Future<TestGesture> grab(WidgetTester tester, SystemCategory c) async {
    await tester.ensureVisible(handle(c));
    await settle(tester);
    return tester.startGesture(tester.getCenter(handle(c)));
  }

  Future<void> move(
    WidgetTester tester,
    TestGesture gesture,
    double dx, {
    int steps = 10,
  }) async {
    for (var i = 0; i < steps; i++) {
      await gesture.moveBy(Offset(dx / steps, 0));
      await tester.pump();
    }
  }

  Future<void> drag(WidgetTester tester, SystemCategory c, double dx) async {
    final gesture = await grab(tester, c);
    await move(tester, gesture, dx);
    await gesture.up();
    await settle(tester);
  }

  const restaurants = SystemCategory.restaurants;
  const leisure = SystemCategory.leisure;
  const shopping = SystemCategory.shopping;
  const scale = 80000;

  testWidgets('R10.12 arrastar anda no passo, vibra a cada passo e grava uma '
      'vez, ao soltar', (tester) async {
    await open(tester);
    expect(handle(restaurants), findsNothing);
    await tap(tester, adjust);
    final calls = haptics(tester);
    final target = pixels(tester, restaurants, 15000, scale);

    final gesture = await grab(tester, restaurants);
    final seen = <String>[formatBrl(40000)];
    final moves = target.round();
    for (var i = 0; i < moves; i++) {
      await gesture.moveBy(Offset(target / moves, 0));
      await tester.pump();
      final shown = bubbleText(tester, restaurants);
      if (shown != null && shown != seen.last) seen.add(shown);
    }

    expect(seen.last, formatBrl(55000));
    for (final shown in seen) {
      expect(int.parse(shown.replaceAll(RegExp(r'\D'), '')) % 1000, 0);
    }
    expect(calls, hasLength(seen.length - 1));
    expect(calls.length, lessThan(moves));
    expect(
      tester.getRect(part('bubble', restaurants)).bottom,
      lessThanOrEqualTo(tester.getRect(handle(restaurants)).top + 0.5),
    );
    expect(await writes(), isEmpty);

    await gesture.up();
    await settle(tester);

    expect(await writes(), [(55000, null)]);
    expect((await stored(restaurants))!.amountCents, 55000);
    expect(valueText(tester, restaurants), formatBrl(55000));
    expect(bubbleText(tester, restaurants), isNull);
    await unmountApp(tester);
  });

  testWidgets('R10.12 soltar no mesmo valor não grava', (tester) async {
    await adjusting(tester);
    final dx = pixels(tester, restaurants, 10000, scale);

    final gesture = await grab(tester, restaurants);
    await move(tester, gesture, dx);
    expect(bubbleText(tester, restaurants), formatBrl(50000));
    await move(tester, gesture, -dx);
    await gesture.up();
    await settle(tester);

    expect(await writes(), isEmpty);
    expect(valueText(tester, restaurants), formatBrl(40000));
    await unmountApp(tester);
  });

  testWidgets('R10.12 arrasto cancelado pelo sistema não grava', (
    tester,
  ) async {
    await adjusting(tester);

    final gesture = await grab(tester, restaurants);
    await move(tester, gesture, pixels(tester, restaurants, 10000, scale));
    await gesture.cancel();
    await settle(tester);

    expect(await writes(), isEmpty);
    expect(valueText(tester, restaurants), formatBrl(40000));
    expect(bubbleText(tester, restaurants), isNull);

    await drag(tester, restaurants, pixels(tester, restaurants, 5000, scale));
    expect(await writes(), [(45000, null)]);
    await unmountApp(tester);
  });

  testWidgets('R10.12 a régua não muda durante o arrasto', (tester) async {
    await adjusting(tester);
    final width = pixels(tester, restaurants, scale, scale);

    final gesture = await grab(tester, restaurants);
    await move(tester, gesture, width);
    expect(bubbleText(tester, restaurants), formatBrl(scale));
    await move(tester, gesture, 60);
    expect(bubbleText(tester, restaurants), formatBrl(scale));
    await move(tester, gesture, -60 - width);
    expect(bubbleText(tester, restaurants), formatBrl(40000));
    await move(tester, gesture, -width);
    expect(bubbleText(tester, restaurants), formatBrl(1000));
    await gesture.up();
    await settle(tester);

    expect(await writes(), [(1000, null)]);
    await unmountApp(tester);
  });

  testWidgets('R10.12 arrastar a alça não rola a tela nem troca o mês', (
    tester,
  ) async {
    await adjusting(tester, height: 420);
    final gesture = await grab(tester, restaurants);
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    final before = scroll.pixels;

    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(8, -3));
      await tester.pump();
    }
    await gesture.moveBy(const Offset(0, -80));
    await tester.pump();
    await gesture.up();
    await settle(tester);

    expect(scroll.pixels, before);
    expect(
      find.text(monthHeading(YearMonth(2026, 10), currentYear: 2026)),
      findsOneWidget,
    );
    expect(await writes(), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('R10.12 rolar a tela a partir da alça não mexe no limite', (
    tester,
  ) async {
    await adjusting(tester, height: 420);
    await tester.ensureVisible(handle(restaurants));
    await settle(tester);
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    final before = scroll.pixels;

    await tester.timedDrag(
      handle(restaurants),
      const Offset(0, 120),
      const Duration(milliseconds: 300),
    );
    await settle(tester);

    expect(scroll.pixels, lessThan(before));
    expect(await writes(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R10.12 o valor tocado abre o teclado e grava o exato', (
    tester,
  ) async {
    await adjusting(tester);

    await tap(tester, part('value', restaurants));
    expect(find.byKey(const Key('lancar-save-and-new')), findsNothing);
    for (final digit in '43215'.split('')) {
      await tester.tap(find.byKey(Key('amount-key-$digit')));
    }
    await tester.pump();
    await tester.tap(find.byKey(const Key('lancar-save')));
    await tester.tap(find.byKey(const Key('lancar-save')), warnIfMissed: false);
    await settle(tester);

    expect(await writes(), [(43215, null)]);
    expect(valueText(tester, restaurants), formatBrl(43215));
    expect(find.byType(AnalysisScreen), findsOneWidget);
    expect(find.byKey(const Key('lancar-save')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R10.12 teto percentual grava o percentual equivalente e mostra '
      'o valor recalculado', (tester) async {
    await income();
    await adjusting(tester);
    expect(valueText(tester, leisure), formatBrl(45679));
    final end = limitScaleCents(spentCents: 8000, limitCents: 45679);

    final gesture = await grab(tester, leisure);
    await move(tester, gesture, 60 + pixels(tester, leisure, 321, end));
    await move(tester, gesture, -60);
    expect(bubbleText(tester, leisure), formatBrl(46000));
    await gesture.up();
    await settle(tester);

    expect(await writes(), [(null, 1007)]);
    expect(valueText(tester, leisure), formatBrl(45999));

    await tap(tester, part('value', leisure));
    for (final digit in '50000'.split('')) {
      await tester.tap(find.byKey(Key('amount-key-$digit')));
    }
    await tester.pump();
    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect((await writes()).last, (null, 1095));
    expect((await stored(leisure))!.kind, BudgetKind.percentOfIncome);
    await unmountApp(tester);
  });

  testWidgets('R10.12 com entrada pequena o arrasto não passa de 100% dela', (
    tester,
  ) async {
    await income(5000, 'Rendimento');
    await adjusting(tester);

    final gesture = await grab(tester, leisure);
    await move(tester, gesture, 280);
    expect(bubbleText(tester, leisure), formatBrl(5000));
    await gesture.up();
    await settle(tester);

    expect(await writes(), [(null, 10000)]);
    expect(valueText(tester, leisure), formatBrl(5000));
    await unmountApp(tester);
  });

  testWidgets('R10.12 teto percentual sem base não tem alça e oferece valor '
      'fixo', (tester) async {
    await adjusting(tester);

    expect(handle(leisure), findsNothing);
    expect(find.textContaining('Aguardando entradas'), findsOneWidget);
    await tap(tester, part('fixed', leisure));
    for (final digit in '30000'.split('')) {
      await tester.tap(find.byKey(Key('amount-key-$digit')));
    }
    await tester.pump();
    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect(await writes(), [(30000, null)]);
    expect(handle(leisure), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R10.3 a renda de referência serve de base para a alça', (
    tester,
  ) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(referenceIncomeCents: Value(200000)));
    await adjusting(tester);

    expect(handle(leisure), findsOneWidget);
    expect(valueText(tester, leisure), formatBrl(20000));
    await unmountApp(tester);
  });

  testWidgets('R3.3 acompanhada sem teto define o limite pelo teclado', (
    tester,
  ) async {
    await adjusting(tester);
    expect(handle(shopping), findsNothing);

    await tap(tester, part('define', shopping));
    for (final digit in '25000'.split('')) {
      await tester.tap(find.byKey(Key('amount-key-$digit')));
    }
    await tester.pump();
    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect(await writes(), [(25000, null)]);
    expect(handle(shopping), findsOneWidget);

    await drag(
      tester,
      shopping,
      pixels(
        tester,
        shopping,
        5000,
        limitScaleCents(spentCents: 0, limitCents: 25000),
      ),
    );
    expect((await stored(shopping))!.amountCents, 30000);
    await unmountApp(tester);
  });

  testWidgets('R10.6 o ajuste vale do mês corrente em diante', (tester) async {
    await adjusting(tester);

    await drag(tester, restaurants, pixels(tester, restaurants, 5000, scale));

    expect((await stored(restaurants, 9))!.amountCents, 40000);
    expect((await stored(restaurants))!.amountCents, 45000);
    expect((await stored(restaurants, 12))!.amountCents, 45000);
    await unmountApp(tester);
  });

  testWidgets('R10.12 falha ao gravar volta ao limite anterior e avisa', (
    tester,
  ) async {
    await failOn(55000);
    await adjusting(tester);
    final before = tester.getCenter(handle(restaurants));

    await drag(tester, restaurants, pixels(tester, restaurants, 15000, scale));

    expect(find.text('Não consegui salvar o limite.'), findsOneWidget);
    expect(valueText(tester, restaurants), formatBrl(40000));
    expect(tester.getCenter(handle(restaurants)), before);
    expect((await stored(restaurants))!.amountCents, 40000);
    await unmountApp(tester);
  });

  Future<void> nudge(WidgetTester tester, SystemCategory c) async {
    tester.semantics.increase(
      find.semantics.byLabel(RegExp('^Alça do limite de ${c.label}')),
    );
  }

  testWidgets('R10.12 dois ajustes rápidos gravam os dois, em ordem', (
    tester,
  ) async {
    final handleSemantics = tester.ensureSemantics();
    await adjusting(tester);

    await nudge(tester, restaurants);
    await nudge(tester, restaurants);
    await settle(tester);

    expect(await writes(), [(41000, null), (42000, null)]);
    expect(valueText(tester, restaurants), formatBrl(42000));
    handleSemantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R10.12 arrastar de novo antes do próximo quadro parte do valor '
      'recém-solto', (tester) async {
    await adjusting(tester);
    final dx = pixels(tester, restaurants, 5000, scale);

    final first = await grab(tester, restaurants);
    await move(tester, first, dx);
    await first.up();
    final second = await tester.startGesture(
      tester.getCenter(handle(restaurants)),
    );
    await second.moveBy(Offset(pixels(tester, restaurants, 5000, 90000), 0));
    await second.up();
    await settle(tester);

    expect(await writes(), [(45000, null), (50000, null)]);
    expect(valueText(tester, restaurants), formatBrl(50000));
    await unmountApp(tester);
  });

  for (final (failed, kept) in [(41000, 42000), (42000, 41000)]) {
    testWidgets('R10.12 a falha em $failed não desfaz o ajuste de $kept', (
      tester,
    ) async {
      final handleSemantics = tester.ensureSemantics();
      await failOn(failed);
      await adjusting(tester);

      await nudge(tester, restaurants);
      await nudge(tester, restaurants);
      await settle(tester);

      expect((await stored(restaurants))!.amountCents, kept);
      expect(valueText(tester, restaurants), formatBrl(kept));
      expect(find.text('Não consegui salvar o limite.'), findsOneWidget);
      handleSemantics.dispose();
      await unmountApp(tester);
    });
  }

  testWidgets('R10.6 só o mês corrente em Gastos oferece Ajustar limites', (
    tester,
  ) async {
    await open(tester, side: LedgerSide.income);
    expect(adjust, findsNothing);
    await tap(tester, find.text('Gastos'));
    expect(adjust, findsOneWidget);
    await tap(tester, find.byTooltip('Mês anterior'));
    expect(adjust, findsNothing);
    await unmountApp(tester);
  });

  for (final (what, leave) in [
    ('o lado', find.text('Entradas')),
    ('o mês', find.byTooltip('Mês anterior')),
  ]) {
    testWidgets('R10.12 trocar $what sai do ajuste sem gravar o arrasto', (
      tester,
    ) async {
      await adjusting(tester);
      final gesture = await grab(tester, restaurants);
      await move(tester, gesture, pixels(tester, restaurants, 10000, scale));

      await tester.tap(leave);
      await settle(tester);
      await gesture.up();
      await settle(tester);

      expect(handle(restaurants), findsNothing);
      expect(await writes(), isEmpty);
      await unmountApp(tester);
    });
  }

  testWidgets('R10.6 mês que virou durante o ajuste não grava e sai', (
    tester,
  ) async {
    var now = testToday;
    await adjusting(tester, clock: () => now);
    final gesture = await grab(tester, restaurants);
    await move(tester, gesture, pixels(tester, restaurants, 10000, scale));

    now = DateTime.utc(2026, 11, 1, 12);
    await gesture.up();
    await settle(tester);

    expect(await writes(), isEmpty);
    expect(handle(restaurants), findsNothing);
    expect(adjust, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R10.12 Início e + Lançar mostram o limite novo', (tester) async {
    await adjusting(tester);
    await drag(tester, restaurants, pixels(tester, restaurants, 15000, scale));

    await tap(tester, adjust);
    expect(handle(restaurants), findsNothing);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.textContaining('de ${formatBrl(55000)}'), findsWidgets);

    await tap(tester, find.byKey(const Key('bottom-bar-launch')));
    await tap(tester, find.byKey(Key('category-${restaurants.label}')));
    expect(find.textContaining('de ${formatBrl(55000)}'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('R10.12 a alça tem 48 dp, aumenta, diminui e anuncia o valor', (
    tester,
  ) async {
    final handleSemantics = tester.ensureSemantics();
    await adjusting(tester);
    final size = tester.getSize(handle(restaurants));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(handle(restaurants)),
      matchesSemantics(
        label: 'Alça do limite de ${restaurants.label}',
        value: formatBrl(40000),
        increasedValue: formatBrl(41000),
        decreasedValue: formatBrl(39000),
        isSlider: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        textDirection: TextDirection.ltr,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('limits-state'))),
      isSemantics(label: 'Ajustando limites', isLiveRegion: true),
    );

    tester.semantics.decrease(
      find.semantics.byLabel(RegExp('^Alça do limite de Restaurantes')),
    );
    await settle(tester);

    expect(await writes(), [(39000, null)]);
    expect(tester.getSemantics(handle(restaurants)).value, formatBrl(39000));
    handleSemantics.dispose();
    await unmountApp(tester);
  });

  for (final (extra, label) in [
    (0, 'Dentro · 40%'),
    (-18750, 'Atenção · 87%'),
    (-30000, 'Estourado · 115%'),
  ]) {
    testWidgets('R10.5 a faixa é dita em texto: $label', (tester) async {
      if (extra != 0) await insert('Jantar', extra, restaurants);
      await adjusting(tester);

      expect(
        find.descendant(
          of: part('row', restaurants),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
      await unmountApp(tester);
    });
  }

  testWidgets('R10.5 a faixa acompanha o limite arrastado', (tester) async {
    await insert('Jantar', -30000, restaurants);
    await adjusting(tester);

    final gesture = await grab(tester, restaurants);
    await move(tester, gesture, pixels(tester, restaurants, 15000, 80000));
    await gesture.up();
    await tester.pump();

    expect(find.text('Atenção · 84%'), findsOneWidget);
    await settle(tester);
    expect(find.text('Atenção · 84%'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R10.7 tetos em % acima de 100% avisam no ajuste', (
    tester,
  ) async {
    await budget(SystemCategory.shopping, points: 9500);
    await adjusting(tester);

    expect(
      find.text('Os tetos em % passam de 100% das entradas.'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  const monthTurned = 'O mês virou; o limite não foi alterado.';

  testWidgets('R10.6 mês que virou avisa nas ações da alça', (tester) async {
    var now = testToday;
    final handleSemantics = tester.ensureSemantics();
    await adjusting(tester, clock: () => now);

    now = DateTime.utc(2026, 11, 1, 12);
    await nudge(tester, restaurants);
    await settle(tester);

    expect(find.text(monthTurned), findsOneWidget);
    expect(await writes(), isEmpty);
    expect(handle(restaurants), findsNothing);
    handleSemantics.dispose();
    await unmountApp(tester);
  });

  Future<void> type(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      await tester.tap(find.byKey(Key('amount-key-$digit')));
    }
    await tester.pump();
  }

  final save = find.byKey(const Key('lancar-save'));

  testWidgets('R10.6 mês que virou avisa ao salvar no teclado', (tester) async {
    var now = testToday;
    await adjusting(tester, clock: () => now);
    await tap(tester, part('value', restaurants));

    now = DateTime.utc(2026, 11, 1, 12);
    await type(tester, '43215');
    await tester.tap(save);
    await settle(tester);

    expect(find.text(monthTurned), findsOneWidget);
    expect(await writes(), isEmpty);
    expect(handle(restaurants), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R3.3 categoria que saiu dos acompanhados com o teclado aberto '
      'não grava e avisa', (tester) async {
    await adjusting(tester);
    await tap(tester, part('value', restaurants));

    await CategoriesRepository(
      db,
    ).setTracked(cat[restaurants]!, tracked: false);
    await settle(tester);
    await type(tester, '43215');
    await tester.tap(save);
    await settle(tester);

    expect(
      find.text(
        'Essa categoria saiu dos acompanhados; o limite não foi alterado.',
      ),
      findsOneWidget,
    );
    expect(await writes(), isEmpty);
    await unmountApp(tester);
  });

  testWidgets('R10.2 o teclado grava sobre o teto que vale ao salvar', (
    tester,
  ) async {
    await income();
    await adjusting(tester);
    await tap(tester, part('value', leisure));

    await (db.delete(
      db.budgets,
    )..where((b) => b.categoryId.equals(cat[leisure]!))).go();
    await BudgetsRepository(db).insert(
      Budget(
        id: 'fixo',
        categoryId: cat[leisure]!,
        kind: BudgetKind.fixedAmount,
        amountCents: 20000,
        validFrom: YearMonth(2026, 10),
      ),
    );
    await settle(tester);
    await type(tester, '50000');
    await tester.tap(save);
    await settle(tester);

    expect((await writes()).last, (50000, null));
    await unmountApp(tester);
  });

  testWidgets('R10.3 o teclado grava sobre a base que vale ao salvar', (
    tester,
  ) async {
    await income();
    await adjusting(tester);
    await tap(tester, part('value', leisure));

    await income(456789, 'Extra');
    await settle(tester);
    await type(tester, '50000');
    await tester.tap(save);
    await settle(tester);

    expect(await writes(), [(null, 547)]);
    await unmountApp(tester);
  });

  const tooSmall =
      'Valor pequeno demais para um teto em percentual: '
      'o mínimo é 0,01% das entradas.';

  for (final discreet in [false, true]) {
    testWidgets('R10.12 o teclado recusa percentual abaixo de 0,01% '
        '(discreto: $discreet)', (tester) async {
      await income(40000000);
      await SettingsRepository(
        db,
      ).update(AppSettingsCompanion(discreetMode: Value(discreet)));
      await adjusting(tester);
      await tap(tester, part('value', leisure));

      await type(tester, '3999');

      expect(find.text(tooSmall), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);

      await tester.longPress(find.byKey(const Key('amount-key-backspace')));
      await type(tester, '4000');

      expect(find.text(tooSmall), findsNothing);
      await tester.tap(save);
      await settle(tester);
      expect(await writes(), [(null, 1)]);
      await unmountApp(tester);
    });
  }

  testWidgets('R10.12 arrastar abaixo de 0,01% não grava e diz o motivo', (
    tester,
  ) async {
    await income(40000000);
    await adjusting(tester);

    await drag(tester, leisure, -600);

    expect(find.text(tooSmall), findsOneWidget);
    expect(await writes(), isEmpty);
    expect(valueText(tester, leisure), formatBrl(4000000));
    await unmountApp(tester);
  });

  testWidgets('R10.12 um Error ao gravar descarta o rascunho, avisa e não '
      'registra valores', (tester) async {
    await adjusting(tester);
    crash.amountCents = 55000;
    final logged = <String?>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logged.add(message);

    await drag(tester, restaurants, pixels(tester, restaurants, 15000, 80000));
    debugPrint = original;

    expect(tester.takeException(), isNull);
    expect(find.text('Não consegui salvar o limite.'), findsOneWidget);
    expect(valueText(tester, restaurants), formatBrl(40000));
    expect((await stored(restaurants))!.amountCents, 40000);
    expect(logged.single, contains('StateError'));
    expect(logged.single, isNot(contains('55000')));
    await unmountApp(tester);
  });

  testWidgets('R10.1 Definir limite e Trocar dizem a categoria', (
    tester,
  ) async {
    final handleSemantics = tester.ensureSemantics();
    await CategoriesRepository(
      db,
    ).setTracked(cat[SystemCategory.groceries]!, tracked: true);
    await adjusting(tester);

    expect(find.text('Definir limite'), findsNWidgets(2));
    for (final category in [shopping, SystemCategory.groceries]) {
      expect(
        find.semantics.byLabel('Definir limite de ${category.label}'),
        findsOne,
      );
    }
    expect(find.text('Trocar para valor fixo'), findsOneWidget);
    expect(
      find.semantics.byLabel('Trocar para valor fixo o limite de Lazer'),
      findsOne,
    );
    handleSemantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto esconde o valor de aumentar e diminuir', (
    tester,
  ) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    final handleSemantics = tester.ensureSemantics();
    await adjusting(tester);

    final data = tester.getSemantics(handle(restaurants)).getSemanticsData();

    for (final value in [
      data.value,
      data.increasedValue,
      data.decreasedValue,
    ]) {
      expect(value, 'R\$ ••••');
    }
    handleSemantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('R10.12 tocar em Barras sai do ajuste', (tester) async {
    await adjusting(tester);

    await tap(tester, find.text('Barras'));

    expect(handle(restaurants), findsNothing);
    expect(find.byType(CategoryBars), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R10.12 a linha tracejada fica no gasto sobre a régua', (
    tester,
  ) async {
    await adjusting(tester);
    final track = find.descendant(
      of: part('bar', restaurants),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is LimitTrackPainter,
      ),
    );
    final x = tester.getSize(track).width * 16250 / 80000;

    void expectLine() =>
        expect(track, paints..line(p1: Offset(x, 9), p2: Offset(x, 13)));

    expectLine();
    final gesture = await grab(tester, restaurants);
    await move(tester, gesture, pixels(tester, restaurants, 30000, 80000));
    expectLine();
    await gesture.up();
    await settle(tester);
    await unmountApp(tester);
  });

  testWidgets('R10.12 da alça, vertical rola sem gravar e horizontal grava sem '
      'rolar', (tester) async {
    await adjusting(tester, height: 420);
    await tester.ensureVisible(handle(restaurants));
    await settle(tester);
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    final start = scroll.pixels;

    await tester.timedDrag(
      handle(restaurants),
      const Offset(0, 120),
      const Duration(milliseconds: 300),
    );
    await settle(tester);
    final scrolled = scroll.pixels;
    expect(scrolled, lessThan(start));
    expect(await writes(), isEmpty);

    final gesture = await grab(tester, restaurants);
    final held = scroll.pixels;
    await move(tester, gesture, 60);
    for (final dy in [-80.0, 80.0]) {
      await gesture.moveBy(Offset(0, dy));
      await tester.pump();
      expect(scroll.pixels, held);
    }
    await gesture.up();
    await settle(tester);

    expect(scroll.pixels, held);
    expect(await writes(), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto não mostra valores no ajuste', (
    tester,
  ) async {
    await income();
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    final handleSemantics = tester.ensureSemantics();
    await adjusting(tester);
    final values = RegExp(r'R\$\s*\d');

    final gesture = await grab(tester, restaurants);
    await move(tester, gesture, pixels(tester, restaurants, 10000, scale));
    expect(bubbleText(tester, restaurants), contains('••••'));
    expect(find.textContaining(values), findsNothing);
    expect(find.semantics.byLabel(values), findsNothing);
    expect(find.semantics.byValue(values), findsNothing);
    await gesture.up();
    await settle(tester);

    await tap(tester, part('value', restaurants));
    expect(find.textContaining('Limite atual: R\$ ••••'), findsOneWidget);
    expect(find.textContaining(formatBrl(50000)), findsNothing);
    handleSemantics.dispose();
    await unmountApp(tester);
  });

  for (final size in [1.0, 2.0]) {
    testWidgets('R10.12 o ajuste se lê em 320 dp a ${size}x', (tester) async {
      await income();
      await insert('Jantar', -30000, restaurants);
      await adjusting(tester, width: 320, height: 2600, scale: size);

      expect(tester.takeException(), isNull);
      for (final category in [restaurants, leisure, shopping]) {
        final name = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: part('row', category),
            matching: find.text(category.label),
          ),
        );
        expect(name.didExceedMaxLines, isFalse);
        final word = category.label.split(' ').first;
        expect(
          name.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: word.length),
          ),
          hasLength(1),
        );
      }
      for (final category in [restaurants, leisure]) {
        final value = tester.getRect(part('value', category));
        expect(value.left, greaterThanOrEqualTo(0));
        expect(value.right, lessThanOrEqualTo(320));
      }

      await tap(tester, part('value', restaurants));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('lancar-save')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }
}
