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
import 'package:vilanance/investments/presentation/carousel_dots.dart';
import 'package:vilanance/investments/presentation/goal_card.dart';
import 'package:vilanance/investments/presentation/goal_ring.dart';
import 'package:vilanance/investments/presentation/goal_ring_painter.dart';
import 'package:vilanance/investments/presentation/investment_entries.dart';
import 'package:vilanance/investments/presentation/investment_notes.dart';
import 'package:vilanance/investments/presentation/investment_timeline.dart';
import 'package:vilanance/investments/presentation/investments_screen.dart';
import 'package:vilanance/investments/presentation/saved_totals.dart';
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

  const pages = {
    'Meta': GoalCard,
    'Resumo': SavedTotals,
    'Evolução': InvestmentTimeline,
    'Lançamentos': InvestmentEntries,
  };

  Finder dot(String page) =>
      find.byWidgetPredicate((w) => w is CarouselDot && w.name == page);

  void shows(String page) {
    for (final MapEntry(key: name, value: type) in pages.entries) {
      expect(
        find.byType(type),
        name == page ? findsOneWidget : findsNothing,
        reason: '$name com a página $page aberta',
      );
    }
  }

  Future<void> swipe(WidgetTester tester, {required bool forward}) async {
    await tester.timedDrag(
      find.byType(PageView),
      Offset(forward ? -300 : 300, 0),
      const Duration(milliseconds: 200),
    );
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

  testWidgets('T14 as quatro páginas passam com o gesto, ida e volta', (
    tester,
  ) async {
    await invest(40000);
    await open(tester);

    shows('Meta');
    for (final page in ['Resumo', 'Evolução', 'Lançamentos']) {
      await swipe(tester, forward: true);
      shows(page);
    }
    for (final page in ['Evolução', 'Resumo', 'Meta']) {
      await swipe(tester, forward: false);
      shows(page);
    }
    await unmountApp(tester);
  });

  testWidgets('T14 os indicadores levam à página e dizem nome e posição', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await invest(40000);
    await open(tester);

    Matcher indicator(String label, {required bool selected}) => isSemantics(
      label: label,
      isButton: true,
      hasTapAction: true,
      hasSelectedState: true,
      isSelected: selected,
    );
    var position = 0;
    for (final page in pages.keys) {
      final label = '$page, página ${++position} de 4';
      expect(tester.getSize(dot(page)), const Size(48, 48));
      await tester.tap(dot(page));
      await settle(tester);
      shows(page);
      expect(tester.getSemantics(dot(page)), indicator(label, selected: true));
    }
    expect(
      tester.getSemantics(dot('Meta')),
      indicator('Meta, página 1 de 4', selected: false),
    );
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('T14 o indicador acompanha o gesto', (tester) async {
    final semantics = tester.ensureSemantics();
    await invest(40000);
    await open(tester);

    await swipe(tester, forward: true);

    expect(tester.getSemantics(dot('Resumo')), isSemantics(isSelected: true));
    expect(tester.getSemantics(dot('Meta')), isSemantics(isSelected: false));
    semantics.dispose();
    await unmountApp(tester);
  });

  testWidgets('T14 trocar o mês mantém a página', (tester) async {
    await invest(40000);
    await open(tester);
    await tester.tap(dot('Evolução'));
    await settle(tester);

    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);

    shows('Evolução');
    expect(find.text('12 meses até setembro'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T14 sem movimento nenhum não há carrossel', (tester) async {
    await open(tester);

    expect(find.byType(PageView), findsNothing);
    expect(find.byType(CarouselDots), findsNothing);
    expect(find.byType(GoalCard), findsOneWidget);
    expect(find.byType(NothingSavedNote), findsOneWidget);
    expect(find.byType(YieldNote), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T14 ir a outra página e voltar mantém a rolagem', (
    tester,
  ) async {
    for (var i = 0; i < 20; i++) {
      await invest(1000);
    }
    await open(tester);
    tester.view.physicalSize = const Size(412 * 3, 500 * 3);
    await settle(tester);
    await tester.tap(dot('Lançamentos'));
    await settle(tester);
    final entries = find.byType(InvestmentEntries);
    final topBefore = tester.getTopLeft(entries).dy;
    await tester.drag(find.byType(PageView), const Offset(0, -200));
    await settle(tester);
    final scrolled = tester.getTopLeft(entries).dy;
    expect(scrolled, lessThan(topBefore));

    await tester.tap(dot('Meta'));
    await settle(tester);
    await tester.tap(dot('Lançamentos'));
    await settle(tester);

    expect(tester.getTopLeft(entries).dy, scrolled);
    await unmountApp(tester);
  });

  testWidgets('T14 cada página rola sozinha na vertical', (tester) async {
    for (var i = 0; i < 8; i++) {
      await invest(1000);
    }
    await open(tester);
    tester.view.physicalSize = const Size(412 * 3, 500 * 3);
    await settle(tester);
    await tester.tap(dot('Lançamentos'));
    await settle(tester);
    final last = find.byType(InvestmentEntryTile).last;
    final dotTop = tester.getTopLeft(dot('Meta')).dy;
    expect(tester.getTopLeft(last).dy, greaterThan(dotTop));

    await tester.ensureVisible(last);
    await settle(tester);

    expect(tester.getBottomLeft(last).dy, lessThanOrEqualTo(dotTop));
    expect(tester.getTopLeft(dot('Meta')).dy, dotTop);
    await unmountApp(tester);
  });

  testWidgets('T14 os indicadores ficam acima da barra do sistema', (
    tester,
  ) async {
    await invest(40000);
    await pumpApp(tester, db, bottomInset: 48);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.ensureVisible(find.text('Investimentos'));
    await settle(tester);
    await tester.tap(find.text('Investimentos'));
    await settle(tester);

    expect(tester.getBottomLeft(dot('Meta')).dy, lessThanOrEqualTo(915 - 48));
    await unmountApp(tester);
  });

  for (final disabled in [true, false]) {
    testWidgets('T14 o indicador ${disabled ? 'sem' : 'com'} animação', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: disabled);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await invest(40000);
      await open(tester);

      await tester.tap(dot('Lançamentos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      expect(
        find.byType(InvestmentEntries),
        disabled ? findsOneWidget : findsNothing,
      );
      await settle(tester);
      shows('Lançamentos');
      await unmountApp(tester);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('T14 em 320 dp a ${(scale * 100).round()}% o título, a meta e '
        'os indicadores cabem', (tester) async {
      await goal(1234567);
      await invest(234567);
      await open(tester, width: 320, scale: scale);
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      await settle(tester);

      final title = find.descendant(
        of: find.byType(InvestmentsScreen),
        matching: find.text('Investimentos'),
      );
      expectWholeWords(tester, title, 'Investimentos');
      expectWholeWords(tester, find.text('Meta do mês'), 'Meta do mês');
      for (final page in pages.keys) {
        expect(tester.getRect(dot(page)).left, greaterThanOrEqualTo(0));
        expect(tester.getRect(dot(page)).right, lessThanOrEqualTo(320));
        expect(tester.getRect(dot(page)).bottom, lessThanOrEqualTo(640));
      }
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }
}
