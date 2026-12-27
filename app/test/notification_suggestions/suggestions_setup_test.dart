import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/notification_suggestions/data/bank_notifications_bridge.dart';
import 'package:vilanance/notification_suggestions/data/suggestions_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/fake_bank_notifications_bridge.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late FakeBankNotificationsBridge bridge;

  setUp(() {
    db = openTestDatabase();
    bridge = FakeBankNotificationsBridge();
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, db, bankNotifications: bridge);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.tap(find.text('Sugestões do banco'));
    await settle(tester);
  }

  bool isOn(WidgetTester tester) =>
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> toggle(WidgetTester tester) =>
      tapVisible(tester, find.byType(SwitchListTile));

  testWidgets('R14.6 nasce desligada, com a explicação antes de tudo', (
    tester,
  ) async {
    await open(tester);
    expect(isOn(tester), isFalse);
    expect(find.text('Desligado'), findsOneWidget);
    for (final title in [
      'O que é lido',
      'O que é guardado',
      'Nada sai do aparelho',
    ]) {
      expect(
        tester.getTopLeft(find.text(title)).dy,
        lessThan(tester.getTopLeft(find.byType(SwitchListTile)).dy),
      );
    }
    expect(bridge.calls, isNot(contains('openSettings')));
    expect(bridge.calls, isNot(contains('setEnabled:true')));
    await unmountApp(tester);
  });

  testWidgets('R14.6 voltar com a permissão liga', (tester) async {
    await open(tester);
    await toggle(tester);
    expect(bridge.calls.where((c) => c != 'status' && c != 'peek'), [
      'setEnabled:true',
      'openSettings',
    ]);
    expect(isOn(tester), isFalse);

    await background(tester, whileAway: () async => bridge.granted = true);
    expect(isOn(tester), isTrue);
    expect(find.text('Ligado'), findsOneWidget);
    expect(find.text('Abrir a permissão'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R14.6 voltar sem a permissão mostra o que falta', (
    tester,
  ) async {
    await open(tester);
    await toggle(tester);
    await background(tester, whileAway: () async {});
    expect(isOn(tester), isFalse);
    expect(find.text('Falta a permissão'), findsOneWidget);
    expect(find.textContaining('Configuração restrita'), findsOneWidget);

    await tapVisible(tester, find.text('Informações do app'));
    expect(bridge.calls, contains('openAppInfo'));

    await tapVisible(tester, find.text('Deixar desligado'));
    expect(bridge.enabled, isFalse);
    expect(find.text('Desligado'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R14.6 com a permissão já dada, liga sem sair do app', (
    tester,
  ) async {
    bridge.granted = true;
    await open(tester);
    await toggle(tester);
    expect(isOn(tester), isTrue);
    expect(bridge.calls, isNot(contains('openSettings')));
    await unmountApp(tester);
  });

  testWidgets('R14.6 permissão tirada depois aparece como desligada', (
    tester,
  ) async {
    bridge
      ..enabled = true
      ..granted = true;
    await open(tester);
    expect(isOn(tester), isTrue);
    await background(tester, whileAway: () async => bridge.granted = false);
    expect(isOn(tester), isFalse);
    expect(find.text('Falta a permissão'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R14.6 desligar para a coleta e guarda as sugestões', (
    tester,
  ) async {
    bridge
      ..enabled = true
      ..granted = true;
    QueuedNotice notice(String id) => QueuedNotice(
      id: id,
      key: id,
      package: 'com.nu.production',
      title: 'Compra aprovada',
      text: 'Compra de R\$ 10,00 APROVADA em $id',
      postedAt: testToday,
    );
    bridge.queue.add(notice('CAFE'));
    await open(tester);
    bridge.queue.add(notice('BAR'));
    await toggle(tester);

    expect(bridge.enabled, isFalse);
    expect(bridge.queue, isEmpty);
    await background(tester, whileAway: () async {});
    expect(await SuggestionsRepository(db).pending(), hasLength(1));
    await unmountApp(tester);
  });

  testWidgets('R14.6 falha ao ligar avisa e a chave não mente', (tester) async {
    bridge
      ..granted = true
      ..enableError = StateError('canal');
    await open(tester);
    await toggle(tester);
    expect(find.textContaining('Não consegui'), findsOneWidget);
    expect(isOn(tester), isFalse);
    await unmountApp(tester);
  });

  testWidgets('R14.6 falha ao desligar avisa e continua ligada', (
    tester,
  ) async {
    bridge
      ..enabled = true
      ..granted = true
      ..enableError = StateError('canal');
    await open(tester);
    await toggle(tester);
    expect(find.textContaining('Não consegui desligar'), findsOneWidget);
    expect(isOn(tester), isTrue);
    await unmountApp(tester);
  });

  testWidgets('R14.6 tela do sistema que não abre explica o caminho', (
    tester,
  ) async {
    bridge.openError = StateError('sem tela');
    await open(tester);
    await toggle(tester);
    expect(find.textContaining('acesso às notificações'), findsOneWidget);
    expect(find.text('Falta a permissão'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R14.6 toque duplo liga uma vez só', (tester) async {
    bridge
      ..granted = true
      ..enableGate = Completer();
    await open(tester);
    await toggle(tester);
    await toggle(tester);
    expect(bridge.calls.where((c) => c == 'setEnabled:true'), hasLength(1));
    bridge.enableGate!.complete();
    await settle(tester);
    expect(isOn(tester), isTrue);
    await unmountApp(tester);
  });

  testWidgets('R14.6 sem ler a situação a chave não aparece ligada', (
    tester,
  ) async {
    bridge
      ..enabled = true
      ..granted = true;
    await open(tester);
    await background(
      tester,
      whileAway: () async => bridge.statusError = StateError('canal'),
    );
    expect(find.text('Não consegui ler a situação'), findsOneWidget);
    expect(isOn(tester), isFalse);

    bridge.statusError = null;
    await tapVisible(tester, find.text('Tentar de novo'));
    expect(isOn(tester), isTrue);
    await unmountApp(tester);
  });

  testWidgets('R14.9 R13.5 os não entendidos só para ler, e discretos', (
    tester,
  ) async {
    await SuggestionsRepository(db).saveUnread(
      noticeKey: 'k',
      package: 'com.nu.production',
      fingerprint: 'f',
      postedAt: testToday,
      rawText: r'Aviso estranho de R$ 12,00',
    );
    await open(tester);
    final text = find.text(r'Aviso estranho de R$ 12,00');
    await tester.scrollUntilVisible(text, 200);
    expect(find.text('19/10/2026'), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(
            find.ancestor(of: text, matching: find.byType(ListTile)),
          )
          .onTap,
      isNull,
    );

    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(discreetMode: Value(true)));
    await settle(tester);
    expect(find.textContaining('Aviso estranho'), findsNothing);
    expect(find.text('Escondidos no modo discreto.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R14 no iPhone a linha não existe', (tester) async {
    bridge = FakeBankNotificationsBridge(isSupported: false);
    await pumpApp(tester, db, bankNotifications: bridge);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    expect(find.text('Histórico de recebimentos'), findsOneWidget);
    expect(find.text('Sugestões do banco'), findsNothing);
    await unmountApp(tester);
  });
}
