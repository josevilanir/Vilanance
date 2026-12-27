import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/data_wipe.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/notification_suggestions/application/suggestion_intake.dart';
import 'package:vilanance/notification_suggestions/data/bank_notifications_bridge.dart';
import 'package:vilanance/notification_suggestions/data/suggestions_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/fake_bank_notifications_bridge.dart';
import '../support/test_database.dart';

class _FailingSuggestions extends SuggestionsRepository {
  _FailingSuggestions(super.db);

  String? failingMerchant;

  @override
  Future<bool> saveUnderstood({
    required String noticeKey,
    required String package,
    required String fingerprint,
    required DateTime postedAt,
    required int amountCents,
    required String merchant,
    required BankNoticeKind kind,
    int installments = 1,
    DateTime? now,
  }) {
    if (merchant == failingMerchant) throw StateError('disco cheio');
    return super.saveUnderstood(
      noticeKey: noticeKey,
      package: package,
      fingerprint: fingerprint,
      postedAt: postedAt,
      amountCents: amountCents,
      merchant: merchant,
      kind: kind,
      installments: installments,
      now: now,
    );
  }
}

void main() {
  final noon = DateTime.utc(2026, 10, 19, 12);
  late AppDatabase db;
  late FakeBankNotificationsBridge bridge;
  late _FailingSuggestions suggestions;
  late ProviderContainer container;

  QueuedNotice notice(
    String id, {
    String? key,
    String merchant = 'CAFE',
    String title = 'Compra aprovada',
    String? text,
    DateTime? postedAt,
  }) => QueuedNotice(
    id: id,
    key: key ?? 'k-$id',
    package: 'com.nu.production',
    title: title,
    text: text ?? 'Compra de R\$ 10,00 APROVADA em $merchant',
    postedAt: postedAt ?? noon,
  );

  ProviderContainer newContainer() {
    final created = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => noon),
        bankNotificationsBridgeProvider.overrideWithValue(bridge),
        suggestionsRepositoryProvider.overrideWithValue(suggestions),
      ],
    );
    addTearDown(created.dispose);
    return created;
  }

  Future<void> onboard() => SettingsRepository(
    db,
  ).update(const AppSettingsCompanion(onboardingDone: Value(true)));

  Future<List<SuggestionRow>> rows() =>
      db.select(db.notificationSuggestions).get();

  Future<void> collect() => container.read(suggestionIntakeProvider).collect();

  Future<void> wipe() => container.read(wipeAllDataProvider)();

  setUp(() async {
    db = openTestDatabase();
    bridge = FakeBankNotificationsBridge(enabled: true, granted: true);
    suggestions = _FailingSuggestions(db);
    container = newContainer();
    await onboard();
  });

  tearDown(() => db.close());

  test('R14.2 o aviso vira sugestão pendente, e nunca lançamento', () async {
    bridge.queue.add(
      notice('a', text: r'Compra de R$ 300,00 em 3x APROVADA em LOJA'),
    );
    await collect();

    final row = (await rows()).single;
    expect(row.status, SuggestionStatus.pending);
    expect(
      (row.amountCents, row.merchant, row.installments, row.kind),
      (30000, 'LOJA', 3, BankNoticeKind.creditPurchase),
    );
    expect(row.noticeKey, 'k-a');
    expect(row.postedAt.isAtSameMomentAs(noon), isTrue);
    expect(row.rawText, isNull);
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(bridge.queue, isEmpty);
  });

  test('R14.1 o ignorado sai da fila sem gravar nada', () async {
    bridge.queue.add(
      notice('a', title: 'Fatura', text: r'Sua fatura fechou em R$ 900,00'),
    );
    await collect();
    expect(await rows(), isEmpty);
    expect(bridge.queue, isEmpty);
  });

  test('R14.9 o não entendido guarda o texto, e os velhos saem', () async {
    await suggestions.saveUnread(
      noticeKey: 'velho',
      package: 'com.nu.production',
      fingerprint: 'f',
      postedAt: noon.subtract(const Duration(days: 31)),
      rawText: 'velho',
    );
    bridge.queue.add(notice('a', text: r'Algo com R$ 12,00 aconteceu'));
    await collect();

    final row = (await rows()).single;
    expect(row.status, SuggestionStatus.unread);
    expect(row.rawText, 'Compra aprovada\nAlgo com R\$ 12,00 aconteceu');
  });

  test('R14.4 só confirma depois de gravar; falha mantém na fila', () async {
    bridge.queue.addAll([
      notice('a', merchant: 'RUIM'),
      notice('b', merchant: 'BOA'),
    ]);
    suggestions.failingMerchant = 'RUIM';
    await expectLater(collect(), throwsStateError);

    expect([for (final r in await rows()) r.merchant], ['BOA']);
    expect([for (final n in bridge.queue) n.id], ['a']);

    suggestions.failingMerchant = null;
    await collect();
    expect(await rows(), hasLength(2));
    expect(bridge.queue, isEmpty);
  });

  test('R14.4 falha ao confirmar não duplica na volta', () async {
    bridge.queue.add(notice('a'));
    bridge.ackError = StateError('canal');
    await expectLater(collect(), throwsStateError);
    bridge.ackError = null;
    await collect();
    expect(await rows(), hasLength(1));
    expect(bridge.queue, isEmpty);
  });

  test('R14.4 reler a mesma fila não duplica, nem descartada', () async {
    bridge.queue.add(notice('a'));
    await collect();
    final id = (await rows()).single.id;
    await suggestions.changeStatus(
      id,
      from: SuggestionStatus.pending,
      to: SuggestionStatus.discarded,
    );
    bridge.queue.addAll([
      notice('a2', key: 'k-a', postedAt: noon.add(const Duration(hours: 1))),
      notice('a3', postedAt: noon.add(const Duration(minutes: 5))),
    ]);
    await collect();

    expect((await rows()).single.status, SuggestionStatus.discarded);
    expect(bridge.queue, isEmpty);
  });

  test('R14.4 a mesma compra mais de 5 minutos depois é outra', () async {
    bridge.queue.addAll([
      notice('a'),
      notice('b', postedAt: noon.add(const Duration(minutes: 6))),
    ]);
    await collect();
    expect(await rows(), hasLength(2));
  });

  test('R14.4 duas coletas ao mesmo tempo vão uma de cada vez', () async {
    bridge.queue.add(notice('a'));
    bridge.peekGate = Completer();
    final both = [collect(), collect()];
    await pumpEventQueue();
    expect(bridge.calls.where((c) => c == 'peek'), hasLength(1));
    bridge.peekGate!.complete();
    await Future.wait(both);
    expect(await rows(), hasLength(1));
  });

  test('R14.4 duas janelas do app coletando juntas não duplicam', () async {
    bridge.queue.add(notice('a'));
    bridge.peekGate = Completer();
    final both = [
      collect(),
      newContainer().read(suggestionIntakeProvider).collect(),
    ];
    await pumpEventQueue();
    expect(bridge.calls.where((c) => c == 'peek'), hasLength(2));
    bridge.peekGate!.complete();
    await Future.wait(both);
    expect(await rows(), hasLength(1));
  });

  test('R14 falha numa coleta não impede a seguinte', () async {
    bridge.queue.add(notice('a'));
    bridge.peekError = StateError('canal');
    await expectLater(collect(), throwsStateError);
    bridge.peekError = null;
    await collect();
    expect(await rows(), hasLength(1));
  });

  test('R14.6 sem onboarding nada é gravado e o nativo é desligado', () async {
    await wipeAllData(db);
    bridge.queue.add(notice('a'));
    await collect();
    expect(await rows(), isEmpty);
    expect(bridge.calls, ['status', 'setEnabled:false']);
    expect(bridge.queue, isEmpty);
  });

  test('R14 sem suporte nada é chamado, nem ao apagar', () async {
    bridge = FakeBankNotificationsBridge(isSupported: false);
    container = newContainer();
    await collect();
    await wipe();
    expect(bridge.calls, isEmpty);
    expect((await SettingsRepository(db).get()).onboardingDone, isFalse);
  });

  test('R13.6 apagar desliga na hora e espera a coleta em andamento', () async {
    bridge.queue.add(notice('a'));
    bridge.peekGate = Completer();
    final collecting = collect();
    await pumpEventQueue();
    final wiping = wipe();
    await pumpEventQueue();
    expect(bridge.enabled, isFalse);
    expect((await SettingsRepository(db).get()).onboardingDone, isTrue);

    bridge.peekGate!.complete();
    await Future.wait([collecting, wiping]);
    expect(await rows(), isEmpty);
    expect((await SettingsRepository(db).get()).onboardingDone, isFalse);

    await onboard();
    await collect();
    expect(await rows(), isEmpty);
  });

  test('R13.6 outra janela coletando não grava depois de apagar', () async {
    bridge.queue.add(notice('a'));
    bridge.peekGate = Completer();
    final other = newContainer().read(suggestionIntakeProvider).collect();
    await pumpEventQueue();
    await wipe();
    bridge.peekGate!.complete();
    await other;
    expect(await rows(), isEmpty);
  });

  test('R13.6 falha do canal não impede apagar, e tenta de novo', () async {
    bridge.queue.add(notice('a'));
    bridge.enableError = StateError('canal');
    await wipe();
    expect((await SettingsRepository(db).get()).onboardingDone, isFalse);
    expect(bridge.calls, ['setEnabled:false', 'setEnabled:false']);

    await onboard();
    await expectLater(collect(), throwsStateError);
    expect(await rows(), isEmpty);

    bridge.enableError = null;
    await collect();
    expect(bridge.enabled, isFalse);
    expect(await rows(), isEmpty);
  });
}
