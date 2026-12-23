import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/presentation/receipt_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/security/data/device_authenticator.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/shell/routes.dart';

import '../support/fake_authenticator.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late FakeAuthenticator auth;

  setUp(() {
    db = openTestDatabase();
    auth = FakeAuthenticator();
  });

  Future<void> pump(WidgetTester tester) =>
      pumpApp(tester, db, onboarded: false, authenticator: auth);

  final next = find.byKey(const Key('onboarding-next'));

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> advance(WidgetTester tester, int steps) async {
    for (var i = 0; i < steps; i++) {
      await tester.tap(next);
      await settle(tester);
    }
  }

  test('T01 redirecionamento', () {
    String? go(bool? done, String at) =>
        onboardingRedirect(done: done, location: at);
    expect(go(null, Routes.home), isNull);
    expect(go(false, Routes.home), Routes.welcome);
    expect(go(false, Routes.welcome), isNull);
    expect(go(true, Routes.welcome), Routes.home);
    expect(go(true, Routes.transactions), isNull);
  });

  testWidgets(
    'T01 primeira execução abre o onboarding; "Depois" vai ao Início',
    (tester) async {
      await pump(tester);
      expect(
        find.text(
          'Todos os seus gastos, em todos os seus bancos, em um lugar só.',
        ),
        findsOneWidget,
      );
      expect(find.text('Acompanhados'), findsNothing);

      await advance(tester, 1);
      expect(find.text('Suas contas'), findsOneWidget);
      await advance(tester, 1);
      expect(find.text('Pronto'), findsOneWidget);
      await tapVisible(tester, find.text('Depois'));

      expect(find.text('Acompanhados'), findsOneWidget);
      expect((await SettingsRepository(db).get()).onboardingDone, isTrue);
      await unmountApp(tester);
    },
  );

  testWidgets('T01 passo 2 cartão só segue com os dias', (tester) async {
    await pump(tester);
    await advance(tester, 1);
    await tester.tap(find.text('Nubank Cartão'));
    await settle(tester);
    expect(tester.widget<FilledButton>(next).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('Nubank Cartão-fechamento')),
      '25',
    );
    await tester.enterText(
      find.byKey(const Key('Nubank Cartão-vencimento')),
      '2',
    );
    await settle(tester);
    expect(tester.widget<FilledButton>(next).onPressed, isNotNull);

    await advance(tester, 1);
    await tapVisible(tester, find.text('Depois'));
    final card = (await AccountsRepository(
      db,
    ).active()).singleWhere((a) => a.name == 'Nubank Cartão');
    expect((card.closingDay, card.dueDay), (25, 2));
    await unmountApp(tester);
  });

  testWidgets('T01 passo 1 biometria só liga depois de autenticar', (
    tester,
  ) async {
    await pump(tester);
    auth.next = AuthOutcome.failed;
    await tester.tap(find.text('Pedir biometria ao abrir'));
    await settle(tester);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );

    auth.next = AuthOutcome.unavailable;
    await tester.tap(find.text('Pedir biometria ao abrir'));
    await settle(tester);
    expect(
      find.text(
        'Configure um bloqueio de tela no aparelho para usar a biometria.',
      ),
      findsOneWidget,
    );

    auth.next = AuthOutcome.success;
    await tester.tap(find.text('Pedir biometria ao abrir'));
    await settle(tester);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );

    await advance(tester, 2);
    await tapVisible(tester, find.text('Depois'));
    expect((await SettingsRepository(db).get()).biometricsEnabled, isTrue);
    // Acabou de autenticar: o T00 não cobre a tela.
    expect(find.text('Desbloquear'), findsNothing);
    expect(find.text('Acompanhados'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T01 passo 3 os dois caminhos têm o mesmo peso', (tester) async {
    await pump(tester);
    await advance(tester, 2);
    expect(
      find.widgetWithText(FilledButton, 'Receber fatura ou extrato'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(FilledButton, 'Lançar um gasto'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('T01 passo 3 "Lançar um gasto" abre o T06', (tester) async {
    await pump(tester);
    await advance(tester, 2);
    await tapVisible(tester, find.text('Lançar um gasto'));
    expect(find.byKey(const Key('lancar-amount')), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await settle(tester);
    expect(find.text('Acompanhados'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T01 passo 3 "Receber fatura ou extrato" abre o T05', (
    tester,
  ) async {
    await pump(tester);
    await advance(tester, 2);
    await tapVisible(tester, find.text('Receber fatura ou extrato'));
    expect(find.byType(ReceiptScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Sair'));
    await settle(tester);
    expect(find.text('Acompanhados'), findsOneWidget);
    await unmountApp(tester);
  });
}
