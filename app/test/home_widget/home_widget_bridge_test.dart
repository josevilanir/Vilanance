import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/home_widget/application/widget_summary.dart';
import 'package:vilanance/home_widget/data/home_widget_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('vilanance/home_widget');
  final calls = <MethodCall>[];
  Object? reply;

  Future<ByteData?> fromNative(String method) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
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

  HomeWidgetBridge bridgeOn(TargetPlatform platform) {
    debugDefaultTargetPlatformOverride = platform;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container.read(homeWidgetBridgeProvider);
  }

  test('R21.2 publish manda só as chaves e os tipos do contrato', () async {
    await bridgeOn(TargetPlatform.android).publish(
      WidgetSummary(
        month: YearMonth(2026, 3),
        title: 'Março',
        value: 'R\$ 812,40 de R\$ 1.350,00',
        percent: 60,
        band: BudgetBand.attention,
      ),
    );

    expect(calls.single.method, 'publish');
    expect(calls.single.arguments, {
      'month': '2026-03',
      'title': 'Março',
      'value': 'R\$ 812,40 de R\$ 1.350,00',
      'percent': 60,
      'band': 'attention',
    });
  });

  test('R21.3 sem barra, porcentagem e faixa vão nulas', () async {
    await bridgeOn(TargetPlatform.android).publish(
      WidgetSummary(
        month: YearMonth(2026, 12),
        title: 'Dezembro',
        value: 'R\$ ••••',
      ),
    );

    expect(calls.single.arguments, {
      'month': '2026-12',
      'title': 'Dezembro',
      'value': 'R\$ ••••',
      'percent': null,
      'band': null,
    });
  });

  test('R21.2 clear chama o canal sem argumento', () async {
    await bridgeOn(TargetPlatform.android).clear();

    expect(calls.single.method, 'clear');
    expect(calls.single.arguments, isNull);
  });

  test('R21.5 takeLaunch pergunta ao nativo e devolve a resposta', () async {
    final bridge = bridgeOn(TargetPlatform.android);
    reply = true;

    expect(await bridge.takeLaunch(), isTrue);
    expect(calls.single.method, 'takeLaunch');
    expect(calls.single.arguments, isNull);

    reply = null;
    expect(await bridge.takeLaunch(), isFalse);
  });

  test('R21.5 launch do nativo vira aviso, sem consumir o pedido', () async {
    final bridge = bridgeOn(TargetPlatform.android);
    var warnings = 0;
    final subscription = bridge.launches.listen((_) => warnings++);
    addTearDown(subscription.cancel);

    await fromNative('launch');
    await fromNative('outro');
    await pumpEventQueue();

    expect(warnings, 1);
    expect(calls, isEmpty);
  });

  test('R21.5 descartada a ponte, o canal fica sem ouvinte', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final container = ProviderContainer();
    var isClosed = false;
    container
        .read(homeWidgetBridgeProvider)
        .launches
        .listen((_) {}, onDone: () => isClosed = true);

    container.dispose();
    await pumpEventQueue();
    final answer = await fromNative('launch');

    expect(isClosed, isTrue);
    expect(answer, isNull);
  });

  test('R21 no iOS nada é chamado', () async {
    final bridge = bridgeOn(TargetPlatform.iOS);

    await bridge.publish(
      WidgetSummary(month: YearMonth(2026, 12), title: 'D', value: 'v'),
    );
    await bridge.clear();
    var warnings = 0;
    final subscription = bridge.launches.listen((_) => warnings++);
    addTearDown(subscription.cancel);
    await fromNative('launch');
    await pumpEventQueue();

    expect(await bridge.takeLaunch(), isFalse);
    expect(warnings, 0);
    expect(calls, isEmpty);
  });
}
