import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/notification_suggestions/data/bank_notifications_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('vilanance/bank_notifications');
  final calls = <MethodCall>[];
  Object? reply;

  Future<void> fromNative(String method) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
        (_) {},
      );

  setUp(() {
    calls.clear();
    reply = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return reply;
        });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  BankNotificationsBridge bridgeOn(TargetPlatform platform) {
    debugDefaultTargetPlatformOverride = platform;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container.read(bankNotificationsBridgeProvider);
  }

  const good = {
    'id': 'n1',
    'key': 'k1',
    'package': 'com.nu.production',
    'title': 'Compra aprovada',
    'text': 'texto',
    'postedAt': 1791979200000,
  };

  test('R14.6 lê a opção e a permissão; sem resposta, desligado', () async {
    final bridge = bridgeOn(TargetPlatform.android);
    expect(await bridge.status(), (enabled: false, granted: false));

    reply = {'enabled': true, 'granted': false};
    expect(await bridge.status(), (enabled: true, granted: false));

    reply = {'enabled': false, 'granted': true};
    expect(await bridge.status(), (enabled: false, granted: true));
  });

  test('R14.6 liga, desliga e abre as telas do sistema', () async {
    final bridge = bridgeOn(TargetPlatform.android);
    await bridge.setEnabled(enabled: true);
    await bridge.setEnabled(enabled: false);
    await bridge.openSettings();
    await bridge.openAppInfo();

    expect(
      [for (final c in calls) (c.method, c.arguments.toString())],
      [
        ('setEnabled', '{enabled: true}'),
        ('setEnabled', '{enabled: false}'),
        ('openSettings', 'null'),
        ('openAppInfo', 'null'),
      ],
    );
  });

  test('R14.4 item malformado não impede os outros', () async {
    reply = [
      'lixo',
      null,
      {...good, 'postedAt': 'ontem'},
      {...good, 'postedAt': 8640000000000001},
      {...good}..remove('key'),
      good,
    ];
    final notices = await bridgeOn(TargetPlatform.android).peek();

    final notice = notices.single;
    expect(
      (notice.id, notice.key, notice.package, notice.title, notice.text),
      ('n1', 'k1', 'com.nu.production', 'Compra aprovada', 'texto'),
    );
    expect(notice.postedAt, DateTime.utc(2026, 10, 14, 12));
  });

  test('R14.4 confirma a retirada pelos ids', () async {
    await bridgeOn(TargetPlatform.android).ack({'a', 'b'});
    expect(calls.single.method, 'ack');
    expect(calls.single.arguments, {
      'ids': ['a', 'b'],
    });
  });

  test('R14 arrived do nativo vira aviso', () async {
    final bridge = bridgeOn(TargetPlatform.android);
    var warnings = 0;
    final subscription = bridge.arrivals.listen((_) => warnings++);
    addTearDown(subscription.cancel);

    await fromNative('arrived');
    await fromNative('outro');
    await pumpEventQueue();

    expect(warnings, 1);
  });

  test('R14 no iOS nada é chamado', () async {
    final bridge = bridgeOn(TargetPlatform.iOS);

    expect(bridge.isSupported, isFalse);
    expect(await bridge.status(), (enabled: false, granted: false));
    await bridge.setEnabled(enabled: true);
    await bridge.openSettings();
    await bridge.openAppInfo();
    expect(await bridge.peek(), isEmpty);
    await bridge.ack({'a'});
    expect(calls, isEmpty);
  });
}
