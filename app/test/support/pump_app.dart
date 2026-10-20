import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';

/// "Hoje" fixo dos testes de widget: 19/10/2026, meio-dia UTC.
final testToday = DateTime.utc(2026, 10, 19, 12);

/// Sobe o app inteiro sobre o banco em memória dado, com o relógio fixo.
Future<void> pumpApp(
  WidgetTester tester,
  AppDatabase db, {
  DateTime? today,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(412 * 3, 915 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today ?? testToday),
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

/// Desmonta a árvore no fim do teste. O Drift agenda um timer zero ao
/// cancelar cada stream; o `pump` o drena antes da checagem de timers
/// pendentes, que roda antes do tearDown. O banco fecha no tearDown.
Future<void> unmountApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 1));
}
