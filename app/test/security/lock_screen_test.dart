import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/security/application/app_lock.dart';
import 'package:vilanance/security/data/device_authenticator.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/fake_authenticator.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late FakeAuthenticator auth;
  late DateTime now;

  setUp(() async {
    db = openTestDatabase();
    auth = FakeAuthenticator();
    now = testToday;
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(biometricsEnabled: Value(true)));
  });

  Future<void> pump(WidgetTester tester) =>
      pumpApp(tester, db, clock: () => now, authenticator: auth);

  /// Sai e volta passando pelos estados intermediários, como o engine faz.
  Future<void> background(WidgetTester tester, Duration away) async {
    const out = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    out.forEach(tester.binding.handleAppLifecycleStateChanged);
    now = now.add(away);
    out.reversed
        .skip(1)
        .followedBy([AppLifecycleState.resumed])
        .forEach(tester.binding.handleAppLifecycleStateChanged);
    await settle(tester);
  }

  final unlockButton = find.text('Desbloquear');
  final home = find.text('Acompanhados');

  group('shouldRelock', () {
    final hiddenAt = DateTime.utc(2026, 10, 19, 12);

    test('R13.2 rebloqueia a partir do tempo configurado', () {
      bool relock(int seconds) => shouldRelock(
        hiddenAt: hiddenAt,
        now: hiddenAt.add(Duration(seconds: seconds)),
        lockAfterSeconds: 30,
      );
      expect(relock(29), isFalse);
      expect(relock(30), isTrue);
    });
  });

  testWidgets('R13.1 sem biometria ligada, o app abre direto', (tester) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(biometricsEnabled: Value(false)));
    await pump(tester);
    expect(home, findsOneWidget);
    expect(unlockButton, findsNothing);
    expect(auth.prompts, 0);
    await unmountApp(tester);
  });

  testWidgets('R13.1 abre no T00 com o prompt aberto e nenhum dado', (
    tester,
  ) async {
    auth.hold = true;
    await pump(tester);
    expect(unlockButton, findsOneWidget);
    expect(auth.isOpen, isTrue);
    expect(home, findsNothing);
    expect(find.textContaining(r'R$'), findsNothing);

    auth.answer(AuthOutcome.success);
    await settle(tester);
    expect(unlockButton, findsNothing);
    expect(home, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('cancelar mantém o T00; Desbloquear reabre o prompt', (
    tester,
  ) async {
    auth.next = AuthOutcome.failed;
    await pump(tester);
    expect(auth.prompts, 1);
    expect(unlockButton, findsOneWidget);

    auth.next = AuthOutcome.success;
    await tester.tap(unlockButton);
    await settle(tester);
    expect(auth.prompts, 2);
    expect(home, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('tentativas demais: avisa e espera um novo toque', (
    tester,
  ) async {
    auth.next = AuthOutcome.lockedOut;
    await pump(tester);
    expect(
      find.text('Muitas tentativas. Espere um pouco e tente de novo.'),
      findsOneWidget,
    );
    expect(home, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('aparelho sem bloqueio de tela: não há como confirmar, abre', (
    tester,
  ) async {
    auth.next = AuthOutcome.unavailable;
    await pump(tester);
    expect(home, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R13.2 rebloqueia após 30 s em segundo plano, não antes', (
    tester,
  ) async {
    await pump(tester);
    expect(home, findsOneWidget);

    await background(tester, const Duration(seconds: 29));
    expect(home, findsOneWidget);
    expect(auth.prompts, 1);

    auth.hold = true;
    await background(tester, const Duration(seconds: 30));
    expect(unlockButton, findsOneWidget);
    expect(auth.isOpen, isTrue);
    expect(home, findsNothing);

    auth.answer(AuthOutcome.success);
    await settle(tester);
    expect(home, findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R13.2 o tempo é o configurado em Ajustes', (tester) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(lockAfterSeconds: Value(300)));
    await pump(tester);
    await background(tester, const Duration(minutes: 4));
    expect(home, findsOneWidget);
    await background(tester, const Duration(minutes: 5));
    expect(auth.prompts, 2);
    await unmountApp(tester);
  });

  testWidgets('o PIN do aparelho tira o app da tela sem rebloquear', (
    tester,
  ) async {
    auth.hold = true;
    await pump(tester);
    await background(tester, const Duration(minutes: 2));
    auth.answer(AuthOutcome.success);
    await settle(tester);
    expect(home, findsOneWidget);
    expect(auth.prompts, 1);
    await unmountApp(tester);
  });
}
