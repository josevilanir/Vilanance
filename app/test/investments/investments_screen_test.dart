import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/investments/application/investment_goal_service.dart';
import 'package:vilanance/investments/application/investments_providers.dart';
import 'package:vilanance/investments/presentation/goal_ring.dart';
import 'package:vilanance/investments/presentation/goal_ring_painter.dart';
import 'package:vilanance/investments/presentation/investments_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/app_fonts.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';
import '../support/type_amount.dart';

class _HeldGoalService extends InvestmentGoalService {
  _HeldGoalService(super.settings, this.saving);

  final Completer<void> saving;
  int calls = 0;

  @override
  Future<void> setGoal(int? cents) {
    calls++;
    return saving.future;
  }
}

String _fixed(String text) => text.replaceAll(r'R$ ', 'R\$\u00A0');

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late String bank;
  var sequence = 0;

  setUp(() async {
    db = openTestDatabase();
    bank = await AccountsRepository(db).create(
      name: 'Nubank',
      institution: Institution.nubank,
      kind: AccountKind.checking,
      now: DateTime.utc(2026),
    );
  });

  Future<void> invest(int cents, {int month = 10}) => insertManualEntry(
    db,
    id: 'i${++sequence}',
    accountId: bank,
    cents: cents,
    date: DateTime.utc(2026, month, 5),
    categoryId: investmentCategoryId,
  );

  Future<void> withdraw(int cents, {int month = 10}) => insertManualEntry(
    db,
    id: 'r${++sequence}',
    accountId: bank,
    cents: cents,
    date: DateTime.utc(2026, month, 6),
    categoryId: investmentWithdrawalCategoryId,
    income: true,
  );

  Future<void> settings(AppSettingsCompanion changes) =>
      SettingsRepository(db).update(changes);

  Future<void> goal(int cents) =>
      settings(AppSettingsCompanion(investmentGoalCents: Value(cents)));

  Future<int?> savedGoal() async =>
      (await SettingsRepository(db).get()).investmentGoalCents;

  Future<void> open(
    WidgetTester tester, {
    double width = 412,
    double scale = 1,
    List<Override> overrides = const [],
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, db, overrides: overrides);
    tester.view.physicalSize = Size(width * 3, 1600 * 3);
    await settle(tester);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.ensureVisible(find.text('Investimentos'));
    await settle(tester);
    await tester.tap(find.text('Investimentos'));
    await settle(tester);
  }

  double ringProgress(WidgetTester tester) => tester
      .widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(GoalRing),
          matching: find.byType(CustomPaint),
        ),
      )
      .map((paint) => paint.painter)
      .whereType<GoalRingPainter>()
      .single
      .progress;

  testWidgets('T14 Ajustes abre Investimentos com o convite para a meta', (
    tester,
  ) async {
    await open(tester);

    expect(find.byType(InvestmentsScreen), findsOneWidget);
    expect(find.text('Definir meta'), findsOneWidget);
    expect(find.byType(GoalRing), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R15.3 o anel mostra o líquido do mês sobre a meta', (
    tester,
  ) async {
    await goal(100000);
    await invest(40000);
    await withdraw(10000);
    await invest(99900, month: 9);
    await open(tester);

    expect(ringProgress(tester), 0.3);
    expect(find.text('30%'), findsOneWidget);
    expect(find.text(_fixed(r'R$ 300,00 de R$ 1.000,00')), findsOneWidget);
    expect(find.text(_fixed(r'Faltam R$ 700,00')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R15.3 acima da meta o anel completa e não passa de 100%', (
    tester,
  ) async {
    await goal(100000);
    await invest(150000);
    await open(tester);

    expect(ringProgress(tester), 1);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Meta do mês cumprida'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R15.3 quase na meta não arredonda para 100%', (tester) async {
    await goal(100000);
    await invest(99999);
    await open(tester);

    expect(find.text('99%'), findsOneWidget);
    expect(find.text(_fixed(r'Faltam R$ 0,01')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R15.3 mês com mais resgate do que aporte fica em zero e diz o '
      'motivo', (tester) async {
    await goal(100000);
    await withdraw(20000);
    await open(tester);

    expect(ringProgress(tester), 0);
    expect(
      find.text(_fixed(r'Você resgatou R$ 200,00 a mais do que aplicou.')),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('T14 trocar o mês muda os números', (tester) async {
    await goal(100000);
    await invest(50000);
    await invest(20000, month: 9);
    await open(tester);
    expect(find.text('50%'), findsOneWidget);

    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);

    expect(find.text('20%'), findsOneWidget);
    expect(ringProgress(tester), 0.2);
    expect(find.text(_fixed(r'R$ 200,00 de R$ 1.000,00')), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R15.3 define, muda e apaga a meta pela tela', (tester) async {
    await invest(25000);
    await open(tester);

    await tester.tap(find.text('Definir meta'));
    await settle(tester);
    expect(find.text('Apagar meta'), findsNothing);
    await typeAmount(tester, '50000');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(await savedGoal(), 50000);
    expect(find.text('50%'), findsOneWidget);

    await tester.tap(find.text('Mudar meta'));
    await settle(tester);
    expect(find.text(_fixed(r'Meta atual: R$ 500,00')), findsOneWidget);
    await typeAmount(tester, '25000');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(await savedGoal(), 25000);
    expect(find.text('Meta do mês cumprida'), findsOneWidget);

    await tester.tap(find.text('Mudar meta'));
    await settle(tester);
    await tester.tap(find.text('Apagar meta'));
    await settle(tester);
    expect(await savedGoal(), isNull);
    expect(find.text('Definir meta'), findsOneWidget);
    expect(find.byType(GoalRing), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T14 falha ao gravar mostra o motivo sem fechar a folha', (
    tester,
  ) async {
    await db.customStatement(
      'CREATE TRIGGER no_goal BEFORE UPDATE OF investment_goal_cents ON '
      "app_settings BEGIN SELECT RAISE(ABORT, 'falha'); END",
    );
    await open(tester);
    await tester.tap(find.text('Definir meta'));
    await settle(tester);
    await typeAmount(tester, '50000');
    await tester.tap(find.text('Salvar'));
    await settle(tester);

    expect(find.text('Não consegui salvar a meta.'), findsOneWidget);
    expect(find.text('Salvar'), findsOneWidget);
    expect(await savedGoal(), isNull);

    await db.customStatement('DROP TRIGGER no_goal');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(await savedGoal(), 50000);
    expect(find.text('Salvar'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T14 fechar a folha enquanto grava não fecha a tela', (
    tester,
  ) async {
    final saving = Completer<void>();
    await open(
      tester,
      overrides: [
        investmentGoalServiceProvider.overrideWithValue(
          _HeldGoalService(SettingsRepository(db), saving),
        ),
      ],
    );
    await tester.tap(find.text('Definir meta'));
    await settle(tester);
    await typeAmount(tester, '50000');
    await tester.tap(find.text('Salvar'));
    await tester.pump();
    await tester.tapAt(const Offset(200, 5));
    await tester.pump();
    saving.complete();
    await settle(tester);

    expect(find.byType(InvestmentsScreen), findsOneWidget);
    expect(find.text('Salvar'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T14 falha com a folha já fechada ainda avisa', (tester) async {
    final saving = Completer<void>();
    final service = _HeldGoalService(SettingsRepository(db), saving);
    await open(
      tester,
      overrides: [investmentGoalServiceProvider.overrideWithValue(service)],
    );
    await tester.tap(find.text('Definir meta'));
    await settle(tester);
    await typeAmount(tester, '50000');
    await tester.tap(find.text('Salvar'));
    await tester.pump();
    await tester.tap(find.text('Salvar'));
    await tester.pump();
    expect(service.calls, 1);

    await tester.tapAt(const Offset(200, 5));
    await settle(tester);
    saving.completeError(StateError('falha'));
    await settle(tester);

    expect(find.text('Não consegui salvar a meta.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T14 falha ao ler os lançamentos é dita na tela', (tester) async {
    await open(
      tester,
      overrides: [
        investmentLedgerProvider.overrideWith(
          (ref) => Stream.error(StateError('falha')),
        ),
      ],
    );

    expect(
      find.text('Não foi possível carregar os investimentos.'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  test('R15.3 o anel só se fecha quando a meta é cumprida', () {
    double sweep(double progress) => GoalRingPainter(
      progress: progress,
      strokeWidth: 18,
      color: Colors.green,
      trackColor: Colors.grey,
    ).sweepFor(83);

    expect(sweep(0.5), closeTo(pi, 0.001));
    expect(sweep(0.99), lessThan(2 * pi - 18 / 83));
    expect(sweep(1), 2 * pi);
  });

  testWidgets('R13.5 o modo discreto esconde valores, percentual e anel', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await goal(100000);
    await invest(100000);
    await settings(const AppSettingsCompanion(discreetMode: Value(true)));
    await open(tester);

    expect(ringProgress(tester), 0);
    expect(find.textContaining('%'), findsNothing);
    expect(find.textContaining('1.000'), findsNothing);
    expect(find.textContaining('cumprida'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'1\.000|%')), findsNothing);
    expect(find.text(_fixed(r'R$ •••• de R$ ••••')), findsOneWidget);

    await tester.tap(find.text('Mudar meta'));
    await settle(tester);
    expect(find.text(_fixed(r'Meta atual: R$ ••••')), findsOneWidget);
    semantics.dispose();
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T14 em 320 dp a ${(scale * 100).round()}% tudo se lê', (
      tester,
    ) async {
      await goal(1234567);
      await invest(234567);
      await open(tester, width: 320, scale: scale);

      final values = _fixed(r'R$ 2.345,67 de R$ 12.345,67');
      expectWholeWords(
        tester,
        find.text(values),
        values,
        inOneLine: [_fixed(r'R$ 2.345,67'), _fixed(r'R$ 12.345,67')],
      );
      final missing = _fixed(r'Faltam R$ 10.000,00');
      expectWholeWords(tester, find.text(missing), missing);
      expectWholeWords(tester, find.text('18%'), '18%');
      expectWholeWords(tester, find.text('Mudar meta'), 'Mudar meta');

      await tester.tap(find.text('Mudar meta'));
      await settle(tester);
      final current = _fixed(r'Meta atual: R$ 12.345,67');
      expectWholeWords(tester, find.text(current), current);
      expectWholeWords(tester, find.text('Apagar meta'), 'Apagar meta');
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });

    testWidgets('T14 em 320 dp a ${(scale * 100).round()}% o convite se lê', (
      tester,
    ) async {
      await open(tester, width: 320, scale: scale);

      const invite =
          'Escolha quanto quer guardar por mês e acompanhe o anel fechar.';
      expectWholeWords(tester, find.text(invite), invite);
      expectWholeWords(tester, find.text('Definir meta'), 'Definir meta');
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }

  testWidgets('T14 com animação desligada o anel já aparece no valor', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await goal(100000);
    await invest(40000);
    await open(tester);

    expect(
      find.descendant(
        of: find.byType(GoalRing),
        matching: find.byType(TweenAnimationBuilder<double>),
      ),
      findsNothing,
    );
    expect(find.text('40%'), findsOneWidget);
    expect(ringProgress(tester), 0.4);
    await unmountApp(tester);
  });
}
