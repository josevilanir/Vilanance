import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/budgets/presentation/budget_tiles.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/home/presentation/tracked_row.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/components.dart';
import 'package:vilanance/theme/tokens.dart';
import 'package:vilanance/transactions/application/lancar_controller.dart';
import 'package:vilanance/transactions/presentation/lancar/budget_preview_card.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';
import '../support/type_amount.dart';

const _barWidth = 200.0;

BoxDecoration _boxDecoration(DecoratedBox box) => switch (box.decoration) {
  final BoxDecoration d => d,
  final other => throw TestFailure('Esperava BoxDecoration, veio $other'),
};

Finder _fillFinder() => find.descendant(
  of: find.byType(BudgetBar),
  matching: find.byType(DecoratedBox),
);

List<DecoratedBox> _fillBoxes(WidgetTester tester) =>
    tester.widgetList<DecoratedBox>(_fillFinder()).toList();

double _baseWidth(WidgetTester tester) =>
    tester.getSize(_fillFinder().first).width;

Future<void> _pumpBar(
  WidgetTester tester,
  Widget bar, {
  Brightness brightness = Brightness.light,
  bool disableAnimations = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildTheme(brightness),
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Center(
          child: SizedBox(width: _barWidth, child: bar),
        ),
      ),
    ),
  ),
);

List<Object?> _captureHaptics(WidgetTester tester) {
  final calls = <Object?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate' &&
        call.arguments == 'HapticFeedbackType.lightImpact') {
      calls.add(call.arguments);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return calls;
}

void main() {
  setUpAll(initDateFormats);

  const modes = <String, (Brightness, VColors)>{
    'claro': (Brightness.light, VColors.light),
    'escuro': (Brightness.dark, VColors.dark),
  };

  for (final MapEntry(key: mode, value: (brightness, c)) in modes.entries) {
    testWidgets(
      'R10.5 pinta 79, 80, 100 e 101% com a cor da faixa de bandFor ($mode)',
      (tester) async {
        final cases = <(int, Color, double)>[
          (79, c.primary, 158),
          (80, c.warningFill, 160),
          (100, c.warningFill, 200),
          (101, c.dangerFill, 200),
        ];

        for (final (spent, expectedColor, expectedWidth) in cases) {
          await _pumpBar(
            tester,
            BudgetBar(
              key: ValueKey<int>(spent),
              fraction: spent / 100,
              band: bandFor(spent, 100),
            ),
            brightness: brightness,
          );
          final fills = _fillBoxes(tester);
          expect(fills, hasLength(1), reason: '$spent%');
          expect(
            _boxDecoration(fills.single).color,
            expectedColor,
            reason: '$spent%',
          );
          expect(
            _baseWidth(tester),
            closeTo(expectedWidth, 0.01),
            reason: '$spent%',
          );
        }
      },
    );

    testWidgets(
      'R10.5 awaitingBase usa primary e sem faixa e sem cor usa text ($mode)',
      (tester) async {
        await _pumpBar(
          tester,
          const BudgetBar(
            key: ValueKey<String>('awaiting'),
            fraction: 0,
            band: BudgetBand.awaitingBase,
          ),
          brightness: brightness,
        );
        expect(_boxDecoration(_fillBoxes(tester).single).color, c.primary);
        expect(_baseWidth(tester), 0);

        await _pumpBar(
          tester,
          const BudgetBar(key: ValueKey<String>('sem-faixa'), fraction: 1.25),
          brightness: brightness,
        );
        expect(_boxDecoration(_fillBoxes(tester).single).color, c.text);
        expect(_baseWidth(tester), closeTo(_barWidth, 0.01));
      },
    );

    testWidgets(
      'R10.5 color informada prevalece sobre a faixa e trilho tem altura 10 e raio 5 ($mode)',
      (tester) async {
        await _pumpBar(
          tester,
          BudgetBar(
            fraction: 0.5,
            band: BudgetBand.exceeded,
            color: c.textVariant,
          ),
          brightness: brightness,
        );

        expect(
          tester.getSize(find.byType(BudgetBar)),
          const Size(_barWidth, 10),
        );
        final clip = tester.widget<ClipRRect>(
          find.descendant(
            of: find.byType(BudgetBar),
            matching: find.byType(ClipRRect),
          ),
        );
        expect(clip.borderRadius, BorderRadius.circular(5));
        final track = tester.widget<ColoredBox>(
          find.descendant(
            of: find.byType(BudgetBar),
            matching: find.byType(ColoredBox),
          ),
        );
        expect(track.color, c.track);
        expect(_boxDecoration(_fillBoxes(tester).single).color, c.textVariant);
      },
    );

    testWidgets(
      'R10.9 trecho extra usa a mesma cor da faixa com 50% de opacidade ($mode)',
      (tester) async {
        await _pumpBar(
          tester,
          BudgetBar(
            key: const ValueKey<String>('att'),
            fraction: 0.5,
            extraFraction: 0.3,
            band: bandFor(80, 100),
          ),
          brightness: brightness,
        );

        final fills = _fillBoxes(tester);
        expect(fills, hasLength(2));
        expect(_boxDecoration(fills[0]).color, c.warningFill);
        expect(
          _boxDecoration(fills[1]).color,
          c.warningFill.withValues(alpha: 0.5),
        );

        final barLeft = tester.getTopLeft(find.byType(BudgetBar)).dx;
        final baseRect = tester.getRect(_fillFinder().at(0));
        final extraRect = tester.getRect(_fillFinder().at(1));
        expect(baseRect.left, closeTo(barLeft, 0.01));
        expect(baseRect.width, closeTo(100, 0.01));
        expect(extraRect.left, closeTo(barLeft + 100, 0.01));
        expect(extraRect.width, closeTo(60, 0.01));

        await _pumpBar(
          tester,
          BudgetBar(
            key: const ValueKey<String>('exc'),
            fraction: 0.7,
            extraFraction: 0.5,
            band: bandFor(120, 100),
          ),
          brightness: brightness,
        );
        final exceededFills = _fillBoxes(tester);
        expect(exceededFills, hasLength(2));
        expect(_boxDecoration(exceededFills[0]).color, c.dangerFill);
        expect(
          _boxDecoration(exceededFills[1]).color,
          c.dangerFill.withValues(alpha: 0.5),
        );
        expect(tester.getSize(_fillFinder().at(0)).width, closeTo(140, 0.01));
        expect(tester.getSize(_fillFinder().at(1)).width, closeTo(60, 0.01));
      },
    );
  }

  testWidgets(
    'mudança de fraction anima em 300 ms e primeira exibição não anima',
    (tester) async {
      await _pumpBar(tester, const BudgetBar(fraction: 0.2));
      expect(_baseWidth(tester), closeTo(40, 0.01));

      await _pumpBar(tester, const BudgetBar(fraction: 0.8));
      expect(_baseWidth(tester), closeTo(40, 0.01));

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(_baseWidth(tester), closeTo(100, 1.0));

      await tester.pump(const Duration(milliseconds: 150));
      expect(_baseWidth(tester), closeTo(160, 0.01));
    },
  );

  testWidgets('animação interrompida segue do ponto em que estava', (
    tester,
  ) async {
    await _pumpBar(tester, const BudgetBar(fraction: 0.2));
    await _pumpBar(tester, const BudgetBar(fraction: 0.8));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final halfway = _baseWidth(tester);
    expect(halfway, closeTo(100, 1));

    await _pumpBar(tester, const BudgetBar(fraction: 0.4));
    expect(_baseWidth(tester), closeTo(halfway, 0.01));

    await tester.pumpAndSettle();
    expect(_baseWidth(tester), closeTo(80, 0.01));
  });

  testWidgets('reduzir movimento no meio da animação vai direto ao fim', (
    tester,
  ) async {
    await _pumpBar(tester, const BudgetBar(fraction: 0.2));
    await _pumpBar(tester, const BudgetBar(fraction: 0.8));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await _pumpBar(
      tester,
      const BudgetBar(fraction: 0.8),
      disableAnimations: true,
    );

    expect(_baseWidth(tester), closeTo(160, 0.01));
  });

  testWidgets('mudança de fraction é imediata com disableAnimations ativo', (
    tester,
  ) async {
    await _pumpBar(
      tester,
      const BudgetBar(fraction: 0.2),
      disableAnimations: true,
    );
    expect(_baseWidth(tester), closeTo(40, 0.01));

    await _pumpBar(
      tester,
      const BudgetBar(fraction: 0.8),
      disableAnimations: true,
    );
    expect(_baseWidth(tester), closeTo(160, 0.01));
  });

  testWidgets('R10.5 sem vibrateOnExceed não vibra ao cruzar 100%', (
    tester,
  ) async {
    final haptics = _captureHaptics(tester);

    await _pumpBar(tester, BudgetBar(fraction: 0.8, band: bandFor(80, 100)));
    await _pumpBar(tester, BudgetBar(fraction: 1.01, band: bandFor(101, 100)));
    await tester.pumpAndSettle();

    expect(haptics, isEmpty);
  });

  testWidgets(
    'R10.5 vibrateOnExceed só vibra ao passar de outra faixa para exceeded',
    (tester) async {
      final haptics = _captureHaptics(tester);

      await _pumpBar(
        tester,
        BudgetBar(
          key: const ValueKey<String>('inicial-estourada'),
          fraction: 1.1,
          band: bandFor(110, 100),
          vibrateOnExceed: true,
        ),
      );
      expect(haptics, isEmpty);

      Future<void> update(int spent) => _pumpBar(
        tester,
        BudgetBar(
          key: const ValueKey<String>('fluxo'),
          fraction: spent / 100,
          band: bandFor(spent, 100),
          vibrateOnExceed: true,
        ),
      );

      await update(79);
      expect(haptics, isEmpty);

      await update(100);
      expect(haptics, isEmpty);

      await update(101);
      expect(haptics, ['HapticFeedbackType.lightImpact']);

      await update(130);
      expect(haptics, hasLength(1));

      await update(90);
      expect(haptics, hasLength(1));

      await update(105);
      expect(haptics, [
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.lightImpact',
      ]);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'R10.9 chave por categoria e mês evita vibração ao trocar para teto já estourado',
    (tester) async {
      final haptics = _captureHaptics(tester);

      await _pumpBar(
        tester,
        BudgetBar(
          key: const ValueKey(('lazer', 2026, 10)),
          fraction: 0.5,
          band: bandFor(50, 100),
          vibrateOnExceed: true,
        ),
      );
      await _pumpBar(
        tester,
        BudgetBar(
          key: const ValueKey(('compras', 2026, 10)),
          fraction: 1.2,
          band: bandFor(120, 100),
          vibrateOnExceed: true,
        ),
      );
      await _pumpBar(
        tester,
        BudgetBar(
          key: const ValueKey(('compras', 2026, 11)),
          fraction: 1.4,
          band: bandFor(140, 100),
          vibrateOnExceed: true,
        ),
      );

      expect(haptics, isEmpty);
    },
  );

  testWidgets(
    'R10.5 e R10.9 telas passam band e chave esperada para BudgetBar',
    (tester) async {
      final db = openTestDatabase();
      final categories = await CategoriesRepository(db).systemIds();
      final leisure = categories[SystemCategory.leisure]!;
      final wallet = (await AccountsRepository(db).wallet()).id;
      await BudgetsRepository(db).insert(
        Budget(
          id: 'teto-lazer',
          categoryId: leisure,
          kind: BudgetKind.fixedAmount,
          amountCents: 45000,
          validFrom: YearMonth(2026, 1),
        ),
      );
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'gasto-lazer',
              accountId: wallet,
              origin: TransactionOrigin.manual,
              purchaseDate: testToday,
              competence: YearMonth.of(testToday),
              cleanDescription: 'Cinema',
              amountCents: -36000,
              type: TransactionType.purchase,
              categoryId: Value(leisure),
              recordStatus: RecordStatus.confirmed,
              reconciliationStatus: const Value(ReconciliationStatus.none),
              createdAt: testToday,
            ),
          );

      await pumpApp(tester, db);

      final homeBar = tester.widget<BudgetBar>(
        find.descendant(
          of: find.byType(TrackedRow),
          matching: find.byType(BudgetBar),
        ),
      );
      expect(homeBar.band, BudgetBand.attention);
      expect(homeBar.vibrateOnExceed, isFalse);

      await tester.tap(find.text('Gerenciar'));
      await settle(tester);

      final tileBar = tester.widget<BudgetBar>(
        find.descendant(
          of: find.byType(TrackedBudgetTile),
          matching: find.byType(BudgetBar),
        ),
      );
      expect(tileBar.band, BudgetBand.attention);
      expect(tileBar.vibrateOnExceed, isFalse);

      await tester.tap(find.byType(BackButton));
      await settle(tester);

      await tester.tap(find.byKey(const Key('bottom-bar-launch')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('category-Lazer')));
      await typeAmount(tester, '10000');
      await settle(tester);

      final previewBar = tester.widget<BudgetBar>(
        find.descendant(
          of: find.byType(BudgetPreviewCard),
          matching: find.byType(BudgetBar),
        ),
      );
      expect(previewBar.band, BudgetBand.exceeded);
      expect(previewBar.vibrateOnExceed, isTrue);
      expect(
        previewBar.key,
        ValueKey((leisure, testToday.year, testToday.month)),
      );

      await unmountApp(tester);
    },
  );

  testWidgets(
    'R10.9 folha + Lançar preserva prévia ao digitar e só vibra ao cruzar 100%',
    (tester) async {
      final haptics = _captureHaptics(tester);
      final db = openTestDatabase();
      final categories = await CategoriesRepository(db).systemIds();
      final leisure = categories[SystemCategory.leisure]!;
      final restaurants = categories[SystemCategory.restaurants]!;
      final wallet = (await AccountsRepository(db).wallet()).id;
      final budgets = BudgetsRepository(db);
      await budgets.insert(
        Budget(
          id: 'teto-lazer',
          categoryId: leisure,
          kind: BudgetKind.fixedAmount,
          amountCents: 45000,
          validFrom: YearMonth(2026, 1),
        ),
      );
      await budgets.insert(
        Budget(
          id: 'teto-restaurantes',
          categoryId: restaurants,
          kind: BudgetKind.fixedAmount,
          amountCents: 30000,
          validFrom: YearMonth(2026, 1),
        ),
      );
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'gasto-lazer',
              accountId: wallet,
              origin: TransactionOrigin.manual,
              purchaseDate: testToday,
              competence: YearMonth.of(testToday),
              cleanDescription: 'Show',
              amountCents: -40000,
              type: TransactionType.purchase,
              categoryId: Value(leisure),
              recordStatus: RecordStatus.confirmed,
              reconciliationStatus: const Value(ReconciliationStatus.none),
              createdAt: testToday,
            ),
          );
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'gasto-restaurantes',
              accountId: wallet,
              origin: TransactionOrigin.manual,
              purchaseDate: testToday,
              competence: YearMonth.of(testToday),
              cleanDescription: 'Jantar',
              amountCents: -32000,
              type: TransactionType.purchase,
              categoryId: Value(restaurants),
              recordStatus: RecordStatus.confirmed,
              reconciliationStatus: const Value(ReconciliationStatus.none),
              createdAt: testToday,
            ),
          );

      await pumpApp(tester, db);
      await tester.tap(find.byKey(const Key('bottom-bar-launch')));
      await settle(tester);

      await tester.tap(find.byKey(const Key('category-Lazer')));
      await settle(tester);
      expect(find.text(r'Lazer: R$ 400,00 de R$ 450,00 (88%)'), findsOneWidget);
      expect(haptics, isEmpty);

      final previewBar = find.descendant(
        of: find.byType(BudgetPreviewCard),
        matching: find.byType(BudgetBar),
      );

      await typeAmount(tester, '400');
      await settle(tester);
      final before = find.text(
        r'Lazer: R$ 400,00 → R$ 404,00 de R$ 450,00 (89%)',
      );
      expect(before, findsOneWidget);

      await tester.tap(find.byKey(const Key('amount-key-0')));
      await tester.pump();
      expect(previewBar, findsOneWidget);
      expect(before, findsOneWidget);
      await settle(tester);
      expect(before, findsNothing);
      expect(
        find.text(r'Lazer: R$ 400,00 → R$ 440,00 de R$ 450,00 (97%)'),
        findsOneWidget,
      );
      expect(haptics, isEmpty);

      await typeAmount(tester, '6000');
      await settle(tester);
      expect(
        find.text(r'Lazer: R$ 400,00 → R$ 460,00 de R$ 450,00 (102%)'),
        findsOneWidget,
      );
      expect(haptics, ['HapticFeedbackType.lightImpact']);

      await typeAmount(tester, '10000');
      await settle(tester);
      expect(
        find.text(r'Lazer: R$ 400,00 → R$ 500,00 de R$ 450,00 (111%)'),
        findsOneWidget,
      );
      expect(haptics, hasLength(2));

      await tester.tap(
        find.byKey(const Key('category-Restaurantes e Delivery')),
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(BudgetPreviewCard),
          matching: find.textContaining('Lazer:'),
        ),
        findsNothing,
      );
      await settle(tester);
      expect(
        find.text(
          r'Restaurantes e Delivery: R$ 320,00 → R$ 420,00 de R$ 300,00 (140%)',
        ),
        findsOneWidget,
      );
      expect(haptics, hasLength(2));

      await budgets.applyClosing(removedId: 'teto-restaurantes');
      await typeAmount(tester, '12000');
      await settle(tester);
      expect(previewBar, findsNothing);
      expect(find.textContaining('Restaurantes e Delivery:'), findsNothing);
      expect(haptics, hasLength(2));

      await unmountApp(tester);
    },
  );

  testWidgets('R10.9 prévia que falha não deixa o valor anterior na tela', (
    tester,
  ) async {
    const failingCents = 6000;
    final budget = Budget(
      id: 'teto-lazer',
      categoryId: 'lazer',
      kind: BudgetKind.fixedAmount,
      amountCents: 45000,
      validFrom: YearMonth(2026, 1),
    );
    Widget cardWith(int cents) => ProviderScope(
      overrides: [
        budgetPreviewProvider.overrideWith((ref, args) async {
          if (args.cents == failingCents) throw Exception('falha de leitura');
          return previewBudget(
            budget,
            spentCents: 40000,
            spentDeltaCents: args.cents,
            monthIncomeCents: 0,
          );
        }),
      ],
      child: MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: BudgetPreviewCard(
            categoryId: 'lazer',
            categoryName: 'Lazer',
            date: testToday,
            cents: cents,
          ),
        ),
      ),
    );

    await tester.pumpWidget(cardWith(4000));
    await tester.pump();
    expect(find.textContaining('Lazer:'), findsOneWidget);

    await tester.pumpWidget(cardWith(failingCents));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Lazer:'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
