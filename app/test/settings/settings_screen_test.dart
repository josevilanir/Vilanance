import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/import_batches/presentation/history_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/notification_suggestions/data/bank_notifications_bridge.dart';
import 'package:vilanance/security/data/device_authenticator.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/fake_authenticator.dart';
import '../support/fake_bank_notifications_bridge.dart';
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

  Future<void> open(
    WidgetTester tester, {
    FakeBankNotificationsBridge? bankNotifications,
  }) async {
    await pumpApp(
      tester,
      db,
      authenticator: auth,
      bankNotifications: bankNotifications,
    );
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
  }

  Future<SettingsRow> settings() => SettingsRepository(db).get();

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200);
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('T07 leva às telas empilhadas', (tester) async {
    await open(tester);
    await tester.tap(find.text('Tetos e acompanhamento'));
    await settle(tester);
    expect(find.byType(BackButton), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await unmountApp(tester);
  });

  testWidgets('T07 abre o Histórico de recebimentos (T11)', (tester) async {
    await open(tester);
    await tester.tap(find.text('Histórico de recebimentos'));
    await settle(tester);
    expect(find.byType(HistoryScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byType(HistoryScreen), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T07 agrupa os itens e não repete o que mora em outra tela', (
    tester,
  ) async {
    await open(tester);

    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = [
      'SEUS BANCOS',
      'Contas',
      'Histórico de recebimentos',
      'CATEGORIAS E REGRAS',
      'Categorias',
      'Regras de estabelecimentos',
      'CONTROLE DO MÊS',
      'Tetos e acompanhamento',
      'SEGURANÇA',
    ];
    for (final (i, text) in order.indexed.skip(1)) {
      expect(y(text), greaterThan(y(order[i - 1])), reason: text);
    }
    expect(find.text('Renda de referência'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R13.1 biometria só liga se o aparelho autenticar', (
    tester,
  ) async {
    await open(tester);
    final toggle = find.text('Pedir biometria ao abrir');

    auth.next = AuthOutcome.unavailable;
    await tapVisible(tester, toggle);
    expect(
      find.text(
        'Configure um bloqueio de tela no aparelho para usar a biometria.',
      ),
      findsOneWidget,
    );
    expect((await settings()).biometricsEnabled, isFalse);

    auth.next = AuthOutcome.success;
    await tapVisible(tester, toggle);
    expect((await settings()).biometricsEnabled, isTrue);
    // Acabou de autenticar: segue nos Ajustes, sem o T00 por cima.
    expect(find.text('Desbloquear'), findsNothing);

    await tapVisible(tester, toggle);
    expect((await settings()).biometricsEnabled, isFalse);
    expect(auth.prompts, 2);
    await unmountApp(tester);
  });

  testWidgets('R13.2 tempo para rebloquear', (tester) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(biometricsEnabled: Value(true)));
    await open(tester);
    await tapVisible(tester, find.text('Bloquear depois de'));
    await tester.tap(find.text('5 minutos'));
    await settle(tester);
    expect((await settings()).lockAfterSeconds, 300);
    expect(find.text('5 minutos em segundo plano'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R13.6 apagar tudo pede duas confirmações e volta ao T01', (
    tester,
  ) async {
    await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
    );
    await open(tester);
    final wipe = find.text('Apagar todos os dados');

    await tapVisible(tester, wipe);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    expect(find.text('Tem certeza?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await settle(tester);
    expect(await AccountsRepository(db).active(), hasLength(2));

    await tapVisible(tester, wipe);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    await tester.tap(find.text('Apagar tudo'));
    await settle(tester);
    expect(
      find.text(
        'Todos os seus gastos, em todos os seus bancos, em um lugar só.',
      ),
      findsOneWidget,
    );
    expect(await AccountsRepository(db).active(), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('R13.6 apagar tudo desliga as sugestões e esvazia a fila', (
    tester,
  ) async {
    final notifications = FakeBankNotificationsBridge(enabled: true);
    await open(tester, bankNotifications: notifications);
    notifications.queue.add(
      QueuedNotice(
        id: 'n1',
        key: 'k1',
        package: 'com.nu.production',
        title: 'Compra aprovada',
        text: r'Compra de R$ 10,00 APROVADA em CAFE',
        postedAt: testToday,
      ),
    );

    await tapVisible(tester, find.text('Apagar todos os dados'));
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    await tester.tap(find.text('Apagar tudo'));
    await settle(tester);

    expect(notifications.enabled, isFalse);
    expect(notifications.queue, isEmpty);
    expect(await db.select(db.notificationSuggestions).get(), isEmpty);
    await unmountApp(tester);
  });
}
