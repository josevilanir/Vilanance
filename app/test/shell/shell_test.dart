import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/shell/bottom_bar.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  testWidgets('barra tem as 4 abas e o + Lançar no centro', (tester) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);

    for (final label in [
      'Início',
      'Transações',
      'Lançar gasto',
      'Receber',
      'Ajustes',
    ]) {
      expect(
        find.descendant(
          of: find.byType(VBottomBar),
          matching: find.bySemanticsLabel(label),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    await tester.tap(find.text('Ajustes'));
    await settle(tester);
    expect(
      find.text('Contas, categorias, regras e segurança.'),
      findsOneWidget,
    );

    await unmountApp(tester);
  });

  testWidgets('R9.1 + Lançar abre o T06 de qualquer aba', (tester) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);

    for (final tab in ['Início', 'Transações', 'Receber', 'Ajustes']) {
      await tester.tap(find.text(tab).last);
      await settle(tester);
      await tester.tap(find.byKey(const Key('bottom-bar-launch')));
      await settle(tester);
      expect(find.byType(BottomSheet), findsOneWidget, reason: tab);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
    }

    await unmountApp(tester);
  });

  testWidgets('R4.8 aba Receber mostra badge com lote em staging', (
    tester,
  ) async {
    final db = openTestDatabase();
    await pumpApp(tester, db);

    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'lote',
            fileName: 'fatura.csv',
            fileHash: 'h',
            format: 'nubankCardCsv',
            status: BatchStatus.staging,
            createdAt: testToday,
            accountId: const Value(null),
          ),
        );
    await settle(tester);
    expect(
      find.bySemanticsLabel('Receber, recebimento pendente'),
      findsOneWidget,
    );

    await unmountApp(tester);
  });
}
