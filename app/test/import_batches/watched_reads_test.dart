import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/application/card_statements_provider.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/import_batches/application/batch_history_service.dart';
import 'package:vilanance/import_batches/application/coverage_providers.dart';
import 'package:vilanance/months/application/month_status_service.dart';

import '../notification_suggestions/suggestion_fixtures.dart';
import '../support/test_database.dart';

void main() {
  final today = DateTime.utc(2026, 10, 19, 12);
  const writeMoments = 60;
  late AppDatabase db;
  late ProviderContainer container;
  late String card;

  Future<void> open() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    card = await addAccount(db);
  }

  Future<void> close() async {
    container.dispose();
    await db.close();
  }

  Future<void> receive(String id, YearMonth month) => db.transaction(() async {
    await db
        .into(db.statements)
        .insert(
          StatementsCompanion.insert(
            id: 'fatura-$id',
            accountId: card,
            referenceMonth: month,
          ),
        );
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: id,
            accountId: Value(card),
            statementId: Value('fatura-$id'),
            fileName: 'f.csv',
            fileHash: 'h',
            format: 'nubankCardCsv',
            status: BatchStatus.confirmed,
            periodStart: Value(month.firstDay),
            periodEnd: Value(month.lastDay),
            createdAt: today,
          ),
        );
  });

  Future<List<int>> momentsThatMissTheWrite<T>(
    StreamProvider<T> Function() provider,
    bool Function(T value) hasTheWrite,
  ) async {
    final missed = <int>[];
    for (var moment = 0; moment < writeMoments; moment++) {
      await open();
      await receive('anterior', YearMonth(2026, 9));
      final subscription = container.listen(provider(), (_, _) {});
      for (var turn = 0; turn < moment; turn++) {
        await Future<void>.value();
      }
      await receive('novo', YearMonth(2026, 10));
      await pumpEventQueue();
      if (!hasTheWrite(subscription.read().requireValue)) missed.add(moment);
      await close();
    }
    return missed;
  }

  test(
    'R12.1 lote gravado durante a primeira leitura muda a cobertura',
    () async {
      final missed = await momentsThatMissTheWrite(
        () => accountCoverageProvider,
        (coverage) =>
            coverage.single.coveredUntil == DateTime.utc(2026, 10, 31),
      );
      expect(missed, isEmpty);
    },
  );

  test('R12.3 lote gravado durante a primeira leitura muda o mês', () async {
    final missed = await momentsThatMissTheWrite(
      () => monthCompletenessProvider(YearMonth(2026, 10)),
      (month) => month.missing.isEmpty,
    );
    expect(missed, isEmpty);
  });

  test(
    'T11 lote gravado durante a primeira leitura entra no histórico',
    () async {
      final missed = await momentsThatMissTheWrite(
        () => batchHistoryProvider,
        (history) => history.length == 2,
      );
      expect(missed, isEmpty);
    },
  );

  test('R1.5 fatura gravada durante a primeira leitura aparece', () async {
    final missed = await momentsThatMissTheWrite(
      () => cardStatementsProvider(card),
      (statements) => statements.length == 2,
    );
    expect(missed, isEmpty);
  });
}
