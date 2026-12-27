import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/notification_suggestions/data/bank_notifications_bridge.dart';
import 'package:vilanance/security/presentation/lock_screen.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/fake_authenticator.dart';
import '../support/fake_bank_notifications_bridge.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late FakeBankNotificationsBridge bridge;

  QueuedNotice notice(String id, String merchant) => QueuedNotice(
    id: id,
    key: id,
    package: 'com.nu.production',
    title: 'Compra aprovada',
    text: 'Compra de R\$ 10,00 APROVADA em $merchant',
    postedAt: testToday,
  );

  Future<int> stored() async =>
      (await db.select(db.notificationSuggestions).get()).length;

  setUp(() {
    db = openTestDatabase();
    bridge = FakeBankNotificationsBridge(enabled: true, granted: true);
  });

  testWidgets('R14 coleta ao montar, no aviso e ao retomar', (tester) async {
    bridge.queue.add(notice('a', 'UM'));
    await pumpApp(tester, db, bankNotifications: bridge);
    expect(await stored(), 1);

    bridge.arrive(notice('b', 'DOIS'));
    await settle(tester);
    expect(await stored(), 2);

    await background(
      tester,
      whileAway: () async => bridge.queue.add(notice('c', 'TRES')),
    );
    expect(await stored(), 3);
    await unmountApp(tester);
  });

  testWidgets('R14.2 nenhum total do mês muda com a sugestão', (tester) async {
    final month = YearMonth.of(testToday);
    final ledger = TransactionsRepository(db);
    final before = summarizeMonth(month, await ledger.ledgerFor(month));
    bridge.queue.add(notice('a', 'UM'));
    await pumpApp(tester, db, bankNotifications: bridge);

    expect(await stored(), 1);
    final after = summarizeMonth(month, await ledger.ledgerFor(month));
    expect(after.spentCents, before.spentCents);
    expect(after.incomeCents, before.incomeCents);
    expect(find.textContaining('10,00'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R14 coleta com o app bloqueado, sem mostrar nada', (
    tester,
  ) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(biometricsEnabled: Value(true)));
    bridge.queue.add(notice('a', 'UM'));
    await pumpApp(
      tester,
      db,
      bankNotifications: bridge,
      authenticator: FakeAuthenticator()..hold = true,
    );
    expect(find.byType(LockScreen), findsOneWidget);
    expect(await stored(), 1);
    await unmountApp(tester);
  });

  testWidgets('R14 falha do canal não derruba o app', (tester) async {
    bridge.peekError = StateError('canal');
    await pumpApp(tester, db, bankNotifications: bridge);
    expect(tester.takeException(), isNull);
    expect(find.text('Início'), findsWidgets);

    bridge
      ..peekError = null
      ..arrive(notice('a', 'UM'));
    await settle(tester);
    expect(await stored(), 1);
    await unmountApp(tester);
  });
}
