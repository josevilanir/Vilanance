import 'dart:ui' show Tristate;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/analysis/presentation/category_donut.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/home/application/home_providers.dart';
import 'package:vilanance/home/presentation/month_header.dart';
import 'package:vilanance/home/presentation/tracked_row.dart';
import 'package:vilanance/import_batches/presentation/receipt_screen.dart';
import 'package:vilanance/months/application/month_status_service.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/application/settings_providers.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/transactions/presentation/list/transactions_screen.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';
import '../support/type_amount.dart';

void main() {
  setUpAll(loadAppFonts);

  setUpAll(initDateFormats);

  late AppDatabase db;
  late String card;
  late Map<SystemCategory, String> cat;

  /// F01: cartão Nubank, Lazer R$ 450 e Restaurantes R$ 600; Compras
  /// acompanhada sem teto.
  Future<void> seedF01() async {
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    cat = await CategoriesRepository(db).systemIds();
    final budgets = BudgetsRepository(db);
    for (final (key, cents) in [
      (SystemCategory.leisure, 45000),
      (SystemCategory.restaurants, 60000),
    ]) {
      await budgets.insert(
        Budget(
          id: 'teto-${key.name}',
          categoryId: cat[key]!,
          kind: BudgetKind.fixedAmount,
          amountCents: cents,
          validFrom: YearMonth(2026, 1),
        ),
      );
    }
  }

  /// Um gasto manual confirmado no cartão, com competência na data da compra.
  Future<void> spend(
    String description,
    SystemCategory category,
    int cents,
    DateTime date,
  ) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: description,
          accountId: card,
          origin: TransactionOrigin.manual,
          purchaseDate: date,
          competence: YearMonth.of(date),
          cleanDescription: description,
          amountCents: -cents,
          type: TransactionType.purchase,
          categoryId: Value(cat[category]),
          recordStatus: RecordStatus.confirmed,
          reconciliationStatus: const Value(ReconciliationStatus.awaiting),
          createdAt: testToday,
        ),
      );

  /// O ListView só constrói o que está perto da tela: alto o bastante para
  /// comparar a ordem de todos os blocos.
  Future<void> growView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 3, 3000 * 3);
    await settle(tester);
  }

  double topOf(WidgetTester tester, String label) =>
      tester.getTopLeft(find.text(label)).dy;

  final september = DateTime.utc(2026, 9, 10);

  setUp(() => db = openTestDatabase());

  testWidgets('F01 começo do mês: Acompanhados zerados e convite a lançar', (
    tester,
  ) async {
    await seedF01();
    await pumpApp(tester, db);

    expect(find.text('Outubro'), findsOneWidget);
    expect(find.text('Acompanhados'), findsOneWidget);
    expect(find.text(r'R$ 0,00 de R$ 1.050,00'), findsOneWidget);
    expect(find.text(r'R$ 0,00 de R$ 450,00'), findsOneWidget);
    expect(find.text('Compras'), findsOneWidget);
    expect(
      find.text(
        'Nenhum gasto acompanhado ainda. Toque em + Lançar quando gastar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Lance seu primeiro gasto'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('lançar pelo "+" da linha atualiza o bloco e conta aguardando', (
    tester,
  ) async {
    await seedF01();
    await pumpApp(tester, db);

    await tester.tap(find.byTooltip('Lançar em Lazer'));
    await settle(tester);
    await typeAmount(tester, '8000');
    await tester.tap(find.byKey(const Key('context-pill-account')));
    await settle(tester);
    await tester.tap(find.text('Nubank Cartão').last);
    await settle(tester);
    await tester.tap(find.byKey(const Key('lancar-save')));
    await settle(tester);

    expect(find.text(r'R$ 80,00 de R$ 1.050,00'), findsOneWidget);
    expect(find.text(r'R$ 80,00 de R$ 450,00'), findsOneWidget);
    expect(find.text('Dentro · 17%'), findsOneWidget);
    expect(find.text('1 lançamento aguardando fatura'), findsOneWidget);
    expect(find.text('Gastos em outubro · em andamento'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto oculta valores e fica gravado', (
    tester,
  ) async {
    await seedF01();
    await pumpApp(tester, db);

    await tester.tap(find.byTooltip('Ocultar valores'));
    await settle(tester);

    expect(find.text(r'R$ 0,00 de R$ 450,00'), findsNothing);
    expect(find.text(r'R$ •••• de R$ ••••'), findsWidgets);
    expect((await SettingsRepository(db).get()).discreetMode, isTrue);
    await unmountApp(tester);
  });

  testWidgets('F08 faixa "Continuar recebimento" com o lote em staging', (
    tester,
  ) async {
    await seedF01();
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'lote',
            accountId: Value(card),
            fileName: 'fatura.csv',
            fileHash: 'h',
            format: 'nubankCardCsv',
            status: BatchStatus.staging,
            createdAt: testToday,
          ),
        );
    await pumpApp(tester, db);

    expect(find.text('Continuar recebimento'), findsOneWidget);
    expect(
      find.text('Nubank Cartão, aguardando sua confirmação'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('R12.3 mês passado sem fatura fica Parcial e diz o que falta', (
    tester,
  ) async {
    await seedF01();
    await spend('Cinema', SystemCategory.leisure, 5000, september);
    await pumpApp(tester, db);
    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);

    expect(find.text('Setembro'), findsOneWidget);
    expect(find.text('Gastos em setembro · parcial'), findsOneWidget);
    expect(find.textContaining('Falta a fatura'), findsNothing);
    await tester.tap(find.byIcon(Icons.error_outline_rounded));
    await settle(tester);
    expect(
      find.textContaining('Falta a fatura do Nubank Cartão'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('T02 "Receber" na folha do que falta abre o T05', (tester) async {
    await seedF01();
    await spend('Cinema', SystemCategory.leisure, 5000, september);
    await pumpApp(tester, db);
    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);

    await tester.tap(find.byIcon(Icons.error_outline_rounded));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Receber'));
    await settle(tester);
    expect(find.byType(ReceiptScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Sair'));
    await settle(tester);
    expect(find.text('Setembro'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T02 mês em andamento: Acompanhados antes do total', (
    tester,
  ) async {
    await seedF01();
    await spend('Cinema', SystemCategory.leisure, 5000, testToday);
    await pumpApp(tester, db);
    await growView(tester);

    expect(
      topOf(tester, 'Acompanhados'),
      lessThan(topOf(tester, 'Gastos em outubro · em andamento')),
    );
    await unmountApp(tester);
  });

  testWidgets(
    'T02 mês parcial: Acompanhados, total, Por categoria, Por conta',
    (tester) async {
      await seedF01();
      await spend('Cinema', SystemCategory.leisure, 5000, september);
      await pumpApp(tester, db);
      await tester.tap(find.byTooltip('Mês anterior'));
      await settle(tester);
      await growView(tester);

      final tops = [
        for (final label in [
          'Acompanhados',
          'Gastos em setembro · parcial',
          'Por categoria',
          'Por conta',
        ])
          topOf(tester, label),
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.text('Maiores estabelecimentos'), findsNothing);
      await unmountApp(tester);
    },
  );

  testWidgets('T02 Por categoria: até 5 sem "Ver todas"', (tester) async {
    await seedF01();
    await spend('Feira', SystemCategory.groceries, 5000, september);
    await pumpApp(tester, db);
    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);
    await growView(tester);

    expect(find.text('Mercado'), findsOneWidget);
    expect(find.text('Ver todas'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 Por categoria: 5 maiores e "Ver todas" abre o T13 no mês', (
    tester,
  ) async {
    await seedF01();
    for (final (i, (description, category)) in [
      ('Feira', SystemCategory.groceries),
      ('Ônibus', SystemCategory.transport),
      ('Aluguel', SystemCategory.housing),
      ('Luz', SystemCategory.bills),
      ('Streaming', SystemCategory.subscriptions),
      ('Farmácia', SystemCategory.health),
    ].indexed) {
      await spend(description, category, 60000 - i * 10000, september);
    }
    await pumpApp(tester, db);
    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);
    await growView(tester);

    expect(find.text('Assinaturas'), findsOneWidget);
    expect(find.text('Saúde'), findsNothing);

    await tester.tap(find.text('Ver todas'));
    await settle(tester);

    final donut = find.byType(CategoryDonut);
    expect(donut, findsOneWidget);
    expect(find.text('Setembro'), findsOneWidget);
    expect(
      find.descendant(of: donut, matching: find.text('Saúde')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('category-entries')), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T02 linha de Acompanhados continua abrindo o Extrato', (
    tester,
  ) async {
    await seedF01();
    await spend('Cinema', SystemCategory.leisure, 5000, testToday);
    await spend('Feira', SystemCategory.groceries, 3000, testToday);
    await pumpApp(tester, db);
    await growView(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(TrackedRow),
        matching: find.text('Lazer'),
      ),
    );
    await settle(tester);

    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(find.text(r'1 lançamento · gastos R$ 50,00'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('"Gerenciar" abre Tetos e o mês não passa do corrente', (
    tester,
  ) async {
    await seedF01();
    await pumpApp(tester, db);

    final next = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right_rounded),
    );
    expect(next.onPressed, isNull);

    await tester.tap(find.text('Gerenciar'));
    await settle(tester);
    expect(find.text('Tetos e acompanhamento'), findsOneWidget);
    await unmountApp(tester);
  });

  group('troca de mês', () {
    Future<void> seedTwoMonths() async {
      await seedF01();
      await spend('Show', SystemCategory.leisure, 90000, september);
      await spend('Cinema', SystemCategory.leisure, 5000, testToday);
    }

    final hero = find.descendant(
      of: find.byKey(const Key('hero-spent')),
      matching: find.byType(Text),
    );
    String shown(WidgetTester tester) => tester.widget<Text>(hero).data!;
    int centsOf(String text) => int.parse(text.replaceAll(RegExp(r'\D'), ''));

    final completeness = monthCompletenessProvider.overrideWith(
      (ref, month) => Stream.value(
        MonthCompleteness(
          month == YearMonth(2026, 10)
              ? MonthStatus.inProgress
              : MonthStatus.complete,
          [
            if (month == YearMonth(2026, 10))
              MissingCoverage(
                'conta',
                DateTime.utc(2026, 10),
                DateTime.utc(2026, 10, 31),
              ),
          ],
          accountCount: month == YearMonth(2026, 10) ? 1 : 2,
        ),
      ),
    );
    Finder text(String value) =>
        find.byWidgetPredicate((w) => w is Text && w.semanticsLabel == value);

    Future<void> goBackAndReceive(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Mês anterior'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
    }

    testWidgets('sem spinner, com o mês dos dados até os novos chegarem', (
      tester,
    ) async {
      await seedTwoMonths();
      await pumpApp(tester, db, overrides: [completeness]);

      await tester.tap(find.byTooltip('Mês anterior'));
      await tester.pump();

      final missing = find.widgetWithIcon(
        IconButton,
        Icons.error_outline_rounded,
      );
      expect(missing, findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Gastos em outubro · em andamento'), findsOneWidget);
      expect(shown(tester), r'R$ 50,00');
      await settle(tester);
      expect(shown(tester), r'R$ 900,00');
      expect(find.text('Gastos em setembro · completo'), findsOneWidget);
      expect(missing, findsNothing);
      await unmountApp(tester);
    });

    testWidgets('o gasto passa por um valor intermediário e fecha exato', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await seedTwoMonths();
      await spend(
        'Teatro',
        SystemCategory.leisure,
        30000,
        DateTime.utc(2026, 8, 10),
      );
      await pumpApp(tester, db, overrides: [completeness]);

      await goBackAndReceive(tester);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Gastos em setembro · completo'), findsOneWidget);
      expect(find.text('+200% vs agosto'), findsOneWidget);
      expect(centsOf(shown(tester)), inExclusiveRange(5000, 90000));
      expect(tester.widget<Text>(hero).semanticsLabel, r'R$ 900,00');
      final balance = tester.widget<Text>(text(r'-R$ 900,00'));
      expect(centsOf(balance.data!), inExclusiveRange(5000, 90000));
      await tester.pumpAndSettle();
      expect(shown(tester), r'R$ 900,00');
      expect(tester.widget<Text>(text(r'-R$ 900,00')).data, r'-R$ 900,00');
      handle.dispose();
      await unmountApp(tester);
    });

    testWidgets('com animações desligadas o número troca de uma vez', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await seedTwoMonths();
      await pumpApp(tester, db);

      await goBackAndReceive(tester);

      expect(shown(tester), r'R$ 900,00');
      await unmountApp(tester);
    });

    testWidgets('no modo discreto nada é contado', (tester) async {
      await seedTwoMonths();
      await pumpApp(tester, db);
      await tester.tap(find.byTooltip('Ocultar valores'));
      await settle(tester);

      await goBackAndReceive(tester);
      await tester.pump(const Duration(milliseconds: 100));

      expect(shown(tester), r'R$ ••••');
      expect(find.byType(TweenAnimationBuilder<int>), findsNothing);
      expect(find.textContaining('900'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('erro no mês novo mostra o erro, não o mês anterior', (
      tester,
    ) async {
      await seedTwoMonths();
      await pumpApp(
        tester,
        db,
        overrides: [
          monthLedgerProvider(
            YearMonth(2026, 8),
          ).overrideWith((ref) => Stream.error(StateError('falhou'))),
        ],
      );

      await tester.tap(find.byTooltip('Mês anterior'));
      await settle(tester);

      expect(find.text('Não foi possível carregar o mês.'), findsOneWidget);
      expect(hero, findsNothing);

      await tester.tap(find.byTooltip('Próximo mês'));
      await settle(tester);
      expect(shown(tester), r'R$ 50,00');
      await unmountApp(tester);
    });
  });

  group('hero e ritmo do mês', () {
    final chart = find.byKey(const Key('pace-chart'));
    final spent = find.byKey(const Key('hero-spent'));
    final chip = find.text('vs mês anterior');
    final money = RegExp(r'R\$ ?\d');

    Future<void> seedPace() async {
      await seedF01();
      for (final (description, cents, date) in [
        ('Agosto', 2000, DateTime.utc(2026, 8, 3)),
        ('Cinema', 7000, september),
        ('Bar', 5000, DateTime.utc(2026, 10, 5)),
        ('Show', 3000, DateTime.utc(2026, 10, 10)),
      ]) {
        await spend(description, SystemCategory.leisure, cents, date);
      }
    }

    Offset dayPoint(WidgetTester tester, int day) {
      final rect = tester.getRect(chart);
      return Offset(rect.left + rect.width * (day - 1) / 30, rect.center.dy);
    }

    Future<TestGesture> dragTo(WidgetTester tester, int day) async {
      final gesture = await tester.startGesture(dayPoint(tester, 15));
      await gesture.moveBy(const Offset(30, 0));
      await gesture.moveTo(dayPoint(tester, day));
      await tester.pump();
      return gesture;
    }

    Future<void> toggle(WidgetTester tester) async {
      await tester.ensureVisible(chip);
      await settle(tester);
      await tester.tap(chip);
      await settle(tester);
    }

    bool chipOn(WidgetTester tester) =>
        tester
            .getSemantics(find.bySemanticsLabel('vs mês anterior'))
            .flagsCollection
            .isToggled ==
        Tristate.isTrue;

    testWidgets('T02 hero: projeção, eixo e rótulo de hoje', (tester) async {
      await seedPace();
      await pumpApp(tester, db);

      expect(find.text('hoje, dia 19'), findsOneWidget);
      expect(find.text('Nesse ritmo, até 31/10'), findsOneWidget);
      expect(find.text(r'R$ 130,53'), findsOneWidget);
      expect(find.text('1 out'), findsOneWidget);
      expect(find.text('31 out'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('mês passado não tem projeção nem rótulo de hoje', (
      tester,
    ) async {
      await seedPace();
      await pumpApp(tester, db);
      await tester.tap(find.byTooltip('Mês anterior'));
      await settle(tester);

      expect(chart, findsOneWidget);
      expect(find.textContaining('hoje'), findsNothing);
      expect(find.textContaining('Nesse ritmo'), findsNothing);
      expect(
        tester.getCenter(chip).dx,
        greaterThan(tester.getCenter(chart).dx),
      );
      await unmountApp(tester);
    });

    testWidgets(
      'cabeçalho começa à esquerda e cabe em 320 dp a 200%',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clockProvider.overrideWithValue(() => testToday),
              discreetModeProvider.overrideWithValue(false),
              toggleDiscreetModeProvider.overrideWithValue(() async {}),
              monthCompletenessProvider.overrideWith(
                (ref, month) => Stream.value(
                  MonthCompleteness(MonthStatus.partial, [
                    MissingCoverage(
                      'conta',
                      DateTime.utc(2026, 9),
                      DateTime.utc(2026, 9, 30),
                    ),
                  ], accountCount: 4),
                ),
              ),
            ],
            child: MaterialApp(
              theme: buildTheme(Brightness.light),
              home: const Scaffold(appBar: HomeAppBar()),
            ),
          ),
        );
        final previous = find.byTooltip('Mês anterior');
        expect(tester.getTopLeft(previous).dx, lessThan(20));

        for (var i = 0; i < 13; i++) {
          await tester.tap(previous);
          await tester.pump();
        }
        await tester.pump();
        expect(find.text('Setembro 2025'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final title = find.text('Setembro 2025');
        final titleBox = tester.renderObject<RenderBox>(title);
        final fontSize =
            MediaQuery.textScalerOf(
              tester.element(title),
            ).scale(tester.widget<Text>(title).style!.fontSize!) *
            tester.getRect(title).height /
            titleBox.size.height;
        expect(fontSize, greaterThanOrEqualTo(14));
        final missing = tester.getRect(
          find.widgetWithIcon(IconButton, Icons.error_outline_rounded),
        );
        final eye = tester.getRect(find.byTooltip('Ocultar valores'));
        expect(missing.height, greaterThanOrEqualTo(48));
        expect(missing.width, greaterThanOrEqualTo(48));
        expect(missing.right, lessThanOrEqualTo(eye.left));
        expect(eye.right, lessThanOrEqualTo(320));
        expect(
          tester.getRect(find.byTooltip('Próximo mês')).right,
          lessThanOrEqualTo(missing.left),
        );
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets('mês de outro ano leva o ano no cabeçalho', (tester) async {
      await pumpApp(tester, db, today: DateTime.utc(2026, 1, 10, 12));
      await tester.tap(find.byTooltip('Mês anterior'));
      await settle(tester);

      expect(find.text('Dezembro 2025'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('arrastar lê o valor do dia, para em hoje e volta ao soltar', (
      tester,
    ) async {
      await seedPace();
      await pumpApp(tester, db);

      var gesture = await dragTo(tester, 7);
      expect(find.text(r'dia 7 · R$ 50,00'), findsOneWidget);
      await gesture.moveTo(dayPoint(tester, 28));
      await tester.pump();
      expect(find.text(r'dia 19 · R$ 80,00'), findsOneWidget);
      await gesture.moveTo(dayPoint(tester, 1) - const Offset(40, 0));
      await tester.pump();
      expect(find.text(r'dia 1 · R$ 0,00'), findsOneWidget);
      final label = tester.getRect(find.text(r'dia 1 · R$ 0,00'));
      expect(label.left, greaterThanOrEqualTo(tester.getRect(chart).left));
      await gesture.up();
      await tester.pump();
      expect(find.text('hoje, dia 19'), findsOneWidget);

      gesture = await dragTo(tester, 7);
      await gesture.cancel();
      await tester.pump();
      expect(find.text('hoje, dia 19'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('rolagem vertical iniciada sobre o gráfico rola a tela', (
      tester,
    ) async {
      await seedPace();
      await pumpApp(tester, db);
      tester.view.physicalSize = const Size(412 * 3, 600 * 3);
      await settle(tester);
      await tester.ensureVisible(chart);
      await settle(tester);
      final before = tester.getTopLeft(chart).dy;

      final gesture = await tester.startGesture(tester.getCenter(chart));
      for (var i = 0; i < 8; i++) {
        await gesture.moveBy(const Offset(0.5, -10));
        await tester.pump();
      }
      expect(find.text('hoje, dia 19'), findsOneWidget);
      await gesture.up();
      await settle(tester);

      expect(tester.getTopLeft(chart).dy, lessThan(before));
      await unmountApp(tester);
    });

    testWidgets('R20.7 chip liga a curva anterior e desliga ao trocar de mês', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await seedPace();
      await pumpApp(tester, db);

      expect(chipOn(tester), isFalse);
      await toggle(tester);
      expect(chipOn(tester), isTrue);
      await tester.tap(find.byTooltip('Mês anterior'));
      await settle(tester);
      expect(chipOn(tester), isFalse);
      await tester.tap(find.byTooltip('Próximo mês'));
      await settle(tester);
      expect(chipOn(tester), isFalse);
      handle.dispose();
      await unmountApp(tester);
    });

    testWidgets('chip continua ligado depois de rolar a tela e voltar', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await seedPace();
      for (final (i, category) in [
        SystemCategory.groceries,
        SystemCategory.transport,
        SystemCategory.housing,
        SystemCategory.bills,
        SystemCategory.health,
      ].indexed) {
        await spend('extra$i', category, 1000, testToday);
      }
      for (var i = 0; i < 8; i++) {
        card = await AccountsRepository(db).create(
          name: 'Carteira $i',
          institution: Institution.nubank,
          kind: AccountKind.creditCard,
          closingDay: 25,
          dueDay: 2,
          now: DateTime.utc(2026),
        );
        await spend('conta$i', SystemCategory.groceries, 100, testToday);
      }
      await pumpApp(tester, db);
      tester.view.physicalSize = const Size(412 * 3, 500 * 3);
      await settle(tester);
      await tester.scrollUntilVisible(
        chip,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await toggle(tester);
      final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
      final offset = list.position.pixels;

      list.position.jumpTo(list.position.maxScrollExtent);
      await settle(tester);
      list.position.jumpTo(offset);
      await settle(tester);

      expect(chipOn(tester), isTrue);
      handle.dispose();
      await unmountApp(tester);
    });

    testWidgets('sem gasto no mês anterior o chip some', (tester) async {
      await seedF01();
      await spend('Bar', SystemCategory.leisure, 5000, testToday);
      await pumpApp(tester, db);

      expect(chart, findsOneWidget);
      expect(chip, findsNothing);
      await unmountApp(tester);
    });

    testWidgets('R13.5 toque duplo no total alterna o modo discreto', (
      tester,
    ) async {
      await seedPace();
      await pumpApp(tester, db);
      Future<void> doubleTap() async {
        await tester.tap(spent);
        await tester.pump(kDoubleTapMinTime);
        await tester.tap(spent);
        await settle(tester);
      }

      await doubleTap();
      expect((await SettingsRepository(db).get()).discreetMode, isTrue);
      expect(find.textContaining(money), findsNothing);
      await doubleTap();
      expect((await SettingsRepository(db).get()).discreetMode, isFalse);
      expect(find.textContaining(money), findsWidgets);
      await unmountApp(tester);
    });

    testWidgets('leitor de tela ouve uma frase só sobre o gráfico', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await seedPace();
      await pumpApp(tester, db);

      expect(
        find.bySemanticsLabel(
          r'Gasto acumulado em outubro até o dia 19: R$ 80,00. '
          r'Projeção até o fim do mês: R$ 130,53.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('hoje, dia')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('1 out')), findsNothing);
      handle.dispose();
      await unmountApp(tester);
    });

    testWidgets('R20.7 modo discreto não mostra valor nenhum', (tester) async {
      final handle = tester.ensureSemantics();
      await seedPace();
      await pumpApp(tester, db);
      await tester.tap(find.byTooltip('Ocultar valores'));
      await settle(tester);

      expect(find.textContaining(money), findsNothing);
      expect(find.bySemanticsLabel(money), findsNothing);
      expect(
        find.bySemanticsLabel(
          RegExp('Gasto acumulado em outubro até o dia 19'),
        ),
        findsOneWidget,
      );
      final gesture = await dragTo(tester, 7);
      expect(find.text(r'dia 7 · R$ ••••'), findsOneWidget);
      expect(find.textContaining(money), findsNothing);
      await gesture.up();
      handle.dispose();
      await unmountApp(tester);
    });
  });
}
