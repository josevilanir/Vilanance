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

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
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

  test('R21 no iOS nada é chamado', () async {
    final bridge = bridgeOn(TargetPlatform.iOS);

    await bridge.publish(
      WidgetSummary(month: YearMonth(2026, 12), title: 'D', value: 'v'),
    );
    await bridge.clear();

    expect(calls, isEmpty);
  });
}
