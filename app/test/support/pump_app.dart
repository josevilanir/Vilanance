import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/home_widget/data/home_widget_bridge.dart';
import 'package:vilanance/import_batches/data/statement_file_source.dart';
import 'package:vilanance/notification_suggestions/data/bank_notifications_bridge.dart';
import 'package:vilanance/people/data/text_sharer.dart';
import 'package:vilanance/security/data/device_authenticator.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import 'fake_authenticator.dart';
import 'fake_bank_notifications_bridge.dart';
import 'fake_home_widget_bridge.dart';
import 'fake_statement_files.dart';
import 'fake_text_sharer.dart';

/// "Hoje" fixo dos testes de widget: 19/10/2026, meio-dia UTC.
final testToday = DateTime.utc(2026, 10, 19, 12);

/// Banco do teste em andamento; [unmountApp] o fecha.
AppDatabase? _db;

/// Sobe o app inteiro sobre o banco em memória dado, com o relógio fixo
/// ([today]) ou controlado pelo teste ([clock]). O onboarding (T01) já vem
/// feito, salvo com [onboarded] falso.
Future<void> pumpApp(
  WidgetTester tester,
  AppDatabase db, {
  DateTime? today,
  DateTime Function()? clock,
  StatementFileSource? files,
  DeviceAuthenticator? authenticator,
  TextSharer? textSharer,
  HomeWidgetBridge? homeWidget,
  BankNotificationsBridge? bankNotifications,
  bool onboarded = true,
  double bottomInset = 0,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(412 * 3, 915 * 3);
  tester.view.devicePixelRatio = 3;
  final inset = FakeViewPadding(bottom: bottomInset * 3);
  tester.view.padding = inset;
  tester.view.viewPadding = inset;
  addTearDown(tester.view.reset);
  _db = db;
  // Teste que falhou antes do unmountApp deixa o banco aberto de propósito:
  // fechar fora da zona falsa espera um timer do Drift que nunca dispara, e a
  // suíte inteira trava. O banco em memória morre com o processo.
  addTearDown(() => _db = null);
  if (onboarded) {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(onboardingDone: Value(true)));
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock ?? () => today ?? testToday),
        // O canal nativo não existe no teste: o seletor é sempre falso.
        statementFileSourceProvider.overrideWithValue(
          files ?? FakeStatementFileSource(),
        ),
        deviceAuthenticatorProvider.overrideWithValue(
          authenticator ?? FakeAuthenticator(),
        ),
        textSharerProvider.overrideWithValue(textSharer ?? FakeTextSharer()),
        homeWidgetBridgeProvider.overrideWithValue(
          homeWidget ?? FakeHomeWidgetBridge(),
        ),
        bankNotificationsBridgeProvider.overrideWithValue(
          bankNotifications ?? FakeBankNotificationsBridge(),
        ),
        ...overrides,
      ],
      child: const VilananceApp(),
    ),
  );
  await settle(tester);
}

/// O banco em memória é síncrono por baixo, mas o Drift entrega as mudanças
/// dos streams por timers zero: avança o relógio falso até tudo assentar.
/// Nunca usar `runAsync` com o banco: a zona real espera o lock do Drift preso
/// por uma consulta da zona falsa, e o teste trava.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 1));
  }
  await tester.pumpAndSettle();
}

Future<void> background(
  WidgetTester tester, {
  required Future<void> Function() whileAway,
}) async {
  const out = [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  out.forEach(tester.binding.handleAppLifecycleStateChanged);
  await whileAway();
  out.reversed
      .skip(1)
      .followedBy([AppLifecycleState.resumed])
      .forEach(tester.binding.handleAppLifecycleStateChanged);
  await settle(tester);
}

/// Fim de todo teste de widget: desmonta a árvore, drena o timer zero que o
/// Drift agenda ao cancelar cada stream (a checagem de timers pendentes roda
/// antes do tearDown) e fecha o banco ainda dentro da zona falsa.
Future<void> unmountApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 1));
  final closing = _db?.close();
  _db = null;
  await tester.pump(const Duration(milliseconds: 1));
  await closing;
}
