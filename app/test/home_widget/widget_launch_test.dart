import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/home/presentation/home_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/onboarding/presentation/onboarding_screen.dart';
import 'package:vilanance/security/data/device_authenticator.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/presentation/detail/detail_screen.dart';
import 'package:vilanance/transactions/presentation/lancar/amount_display.dart';
import 'package:vilanance/transactions/presentation/lancar/lancar_sheet.dart';

import '../support/fake_authenticator.dart';
import '../support/fake_home_widget_bridge.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';
import '../support/type_amount.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late FakeHomeWidgetBridge widget;
  late FakeAuthenticator auth;
  late DateTime now;

  final sheet = find.byType(LancarSheet);
  final everySheet = find.byType(LancarSheet, skipOffstage: false);
  final unlockButton = find.text('Desbloquear');

  Future<void> saveSettings(AppSettingsCompanion changes) =>
      SettingsRepository(db).update(changes);

  Future<void> requireBiometrics() =>
      saveSettings(const AppSettingsCompanion(biometricsEnabled: Value(true)));

  Future<void> insertPurchase() async {
    final card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026),
    );
    final categories = await CategoriesRepository(db).systemIds();
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'm',
            accountId: card,
            origin: TransactionOrigin.manual,
            purchaseDate: DateTime.utc(2026, 10, 12),
            competence: YearMonth(2026, 10),
            cleanDescription: 'Pizza',
            amountCents: -4500,
            type: TransactionType.purchase,
            categoryId: Value(categories[SystemCategory.leisure]),
            recordStatus: RecordStatus.confirmed,
            createdAt: testToday,
          ),
        );
  }

  setUp(() {
    db = openTestDatabase();
    widget = FakeHomeWidgetBridge();
    auth = FakeAuthenticator();
    now = testToday;
  });

  Future<void> pump(WidgetTester tester, {bool onboarded = true}) => pumpApp(
    tester,
    db,
    homeWidget: widget,
    authenticator: auth,
    clock: () => now,
    onboarded: onboarded,
  );

  Future<void> tapAdd(WidgetTester tester) async {
    widget.tapAdd();
    await settle(tester);
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  Future<void> openDetail(WidgetTester tester) async {
    await tester.tap(find.text('Extrato').last);
    await settle(tester);
    await tester.tap(find.text('Pizza'));
    await settle(tester);
    expect(find.byType(DetailScreen), findsOneWidget);
  }

  Future<void> leaveAndTapAdd(WidgetTester tester, Duration away) => background(
    tester,
    whileAway: () async {
      now = now.add(away);
      await tapAdd(tester);
      expect(everySheet, findsNothing);
    },
  );

  group('abrindo o app pelo "+"', () {
    testWidgets('R21.5 sem biometria, abre o T06', (tester) async {
      widget.hasPendingLaunch = true;
      await pump(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 com biometria, o T00 vem antes do T06', (tester) async {
      await requireBiometrics();
      auth.hold = true;
      widget.hasPendingLaunch = true;
      await pump(tester);
      expect(unlockButton, findsOneWidget);
      expect(everySheet, findsNothing);

      auth.answer(AuthOutcome.success);
      await settle(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 biometria falhada não abre e o pedido continua', (
      tester,
    ) async {
      await requireBiometrics();
      auth.next = AuthOutcome.failed;
      widget.hasPendingLaunch = true;
      await pump(tester);
      expect(unlockButton, findsOneWidget);
      expect(everySheet, findsNothing);

      auth.next = AuthOutcome.success;
      await tester.tap(unlockButton);
      await settle(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 dois toques durante o T00 abrem um T06 só', (
      tester,
    ) async {
      await requireBiometrics();
      auth.hold = true;
      await pump(tester);
      await tapAdd(tester);
      await tapAdd(tester);

      auth.answer(AuthOutcome.success);
      await settle(tester);
      expect(everySheet, findsOneWidget);
      await goBack(tester);
      expect(everySheet, findsNothing);
      await unmountApp(tester);
    });
  });

  group('com o app aberto', () {
    testWidgets('R21.5 o "+" abre o T06 direto', (tester) async {
      await pump(tester);
      expect(everySheet, findsNothing);
      await tapAdd(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 abre por cima do detalhe e volta para ele', (
      tester,
    ) async {
      await insertPurchase();
      await pump(tester);
      await openDetail(tester);

      await tapAdd(tester);
      expect(sheet, findsOneWidget);
      await goBack(tester);
      expect(everySheet, findsNothing);
      expect(find.byType(DetailScreen), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 dois toques seguidos abrem um T06 só', (tester) async {
      await pump(tester);
      widget
        ..tapAdd()
        ..tapAdd();
      await settle(tester);
      expect(everySheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 dois avisos, cada um com o seu pedido, abrem um só', (
      tester,
    ) async {
      await pump(tester);
      widget.tapAdd();
      await tester.idle();
      widget.tapAdd();
      await settle(tester);
      expect(everySheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 o pedido sem aviso é lido ao retomar', (tester) async {
      await pump(tester);
      await background(
        tester,
        whileAway: () async => widget.hasPendingLaunch = true,
      );
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 espera o app em primeiro plano', (tester) async {
      await pump(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tapAdd(tester);
      expect(everySheet, findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('R21.5 falha do canal não derruba o app', (tester) async {
      widget.takeError = StateError('segredo');
      final logs = <String>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
      try {
        await pump(tester);
      } finally {
        debugPrint = original;
      }
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(logs.join('\n'), contains('StateError'));
      expect(logs.join('\n'), isNot(contains('segredo')));

      widget.takeError = null;
      await tapAdd(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('R13.2 rebloqueio por tempo', () {
    setUp(requireBiometrics);

    testWidgets('o "+" pede o T00 antes do T06', (tester) async {
      await pump(tester);
      auth.hold = true;
      await leaveAndTapAdd(tester, const Duration(minutes: 1));
      expect(unlockButton, findsOneWidget);
      expect(everySheet, findsNothing);

      auth.answer(AuthOutcome.success);
      await settle(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('com o detalhe aberto, abre depois do desbloqueio', (
      tester,
    ) async {
      await insertPurchase();
      await pump(tester);
      await openDetail(tester);
      auth.hold = true;
      await leaveAndTapAdd(tester, const Duration(minutes: 1));
      expect(unlockButton, findsOneWidget);
      expect(everySheet, findsNothing);

      auth.answer(AuthOutcome.success);
      await settle(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('com o T06 aberto, não abre outro nem perde o valor', (
      tester,
    ) async {
      await pump(tester);
      await tapAdd(tester);
      await typeAmount(tester, '1234');
      await background(
        tester,
        whileAway: () async {
          now = now.add(const Duration(minutes: 1));
          await tapAdd(tester);
        },
      );
      await settle(tester);
      expect(everySheet, findsOneWidget);
      expect(
        tester.widget<AmountDisplay>(find.byType(AmountDisplay)).cents,
        1234,
      );
      await unmountApp(tester);
    });
  });

  group('com o T06 já aberto', () {
    Future<void> expectStillTyped(WidgetTester tester) async {
      await tapAdd(tester);
      expect(everySheet, findsOneWidget);
      expect(
        tester.widget<AmountDisplay>(find.byType(AmountDisplay)).cents,
        1234,
      );
      await goBack(tester);
      expect(everySheet, findsNothing);
    }

    testWidgets('R21.5 aberto pelo "+" do widget', (tester) async {
      await pump(tester);
      await tapAdd(tester);
      await typeAmount(tester, '1234');
      await expectStillTyped(tester);
      await unmountApp(tester);
    });

    testWidgets('R21.5 aberto pelo botão da barra', (tester) async {
      await pump(tester);
      await tester.tap(find.bySemanticsLabel('Lançar gasto ou entrada'));
      await settle(tester);
      await typeAmount(tester, '1234');
      await expectStillTyped(tester);
      await unmountApp(tester);
    });

    testWidgets('R21.5 com o calendário por cima', (tester) async {
      await pump(tester);
      await tapAdd(tester);
      await typeAmount(tester, '1234');
      await tester.tap(find.text('Hoje'));
      await settle(tester);
      await tester.tap(find.text('Outro dia'));
      await settle(tester);
      expect(find.byType(DatePickerDialog), findsOneWidget);

      await tapAdd(tester);
      expect(everySheet, findsOneWidget);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await goBack(tester);
      await expectStillTyped(tester);
      await unmountApp(tester);
    });

    for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
      ('voltando', goBack),
      (
        'tocando fora',
        (tester) async {
          Navigator.of(tester.element(sheet)).pop();
          await settle(tester);
        },
      ),
    ]) {
      testWidgets('R21.5 fechado $name, um novo "+" abre de novo', (
        tester,
      ) async {
        await pump(tester);
        await tapAdd(tester);
        await close(tester);
        expect(everySheet, findsNothing);
        await background(tester, whileAway: () async {});
        expect(everySheet, findsNothing);

        await tapAdd(tester);
        expect(sheet, findsOneWidget);
        await unmountApp(tester);
      });
    }

    testWidgets('R21.5 removido com o app voltando ao T01, abre de novo', (
      tester,
    ) async {
      await pump(tester);
      await tapAdd(tester);
      await saveSettings(
        const AppSettingsCompanion(onboardingDone: Value(false)),
      );
      await settle(tester);
      expect(everySheet, findsNothing);
      await saveSettings(
        const AppSettingsCompanion(onboardingDone: Value(true)),
      );
      await settle(tester);

      await tapAdd(tester);
      expect(sheet, findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('sem onboarding', () {
    Future<void> finishOnboarding(WidgetTester tester) async {
      await saveSettings(
        const AppSettingsCompanion(onboardingDone: Value(true)),
      );
      await settle(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(everySheet, findsNothing);
      await background(tester, whileAway: () async {});
      expect(everySheet, findsNothing);
    }

    testWidgets('R21.5 o "+" no instante em que os dados são apagados', (
      tester,
    ) async {
      await pump(tester);
      await saveSettings(
        const AppSettingsCompanion(onboardingDone: Value(false)),
      );
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.byType(HomeScreen), findsOneWidget);

      await tapAdd(tester);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(everySheet, findsNothing);
      await finishOnboarding(tester);
      await unmountApp(tester);
    });

    testWidgets('R21.5 o pedido que abriu o app é descartado', (tester) async {
      widget.hasPendingLaunch = true;
      await pump(tester, onboarded: false);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(everySheet, findsNothing);
      await finishOnboarding(tester);
      await unmountApp(tester);
    });

    testWidgets('R21.5 o aviso durante o T01 é descartado', (tester) async {
      await pump(tester, onboarded: false);
      await tapAdd(tester);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(everySheet, findsNothing);
      await finishOnboarding(tester);
      await unmountApp(tester);
    });

    testWidgets('R21.5 o pedido sem aviso durante o T01 é descartado', (
      tester,
    ) async {
      await pump(tester, onboarded: false);
      await background(
        tester,
        whileAway: () async => widget.hasPendingLaunch = true,
      );
      expect(everySheet, findsNothing);
      await finishOnboarding(tester);
      await unmountApp(tester);
    });
  });
}
