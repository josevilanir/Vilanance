import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/widget_summary.dart';

abstract interface class HomeWidgetBridge {
  Future<void> publish(WidgetSummary summary);

  Future<void> clear();

  Future<bool> takeLaunch();

  Stream<void> get launches;
}

class PlatformHomeWidgetBridge implements HomeWidgetBridge {
  PlatformHomeWidgetBridge() {
    _channel.setMethodCallHandler(_onCall);
  }

  static const _channel = MethodChannel('vilanance/home_widget');
  final _launches = StreamController<void>.broadcast();

  @override
  Future<void> publish(WidgetSummary summary) =>
      _channel.invokeMethod<void>('publish', {
        'month': summary.month.toString(),
        'title': summary.title,
        'value': summary.value,
        'percent': summary.percent,
        'band': summary.band?.name,
      });

  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');

  @override
  Future<bool> takeLaunch() async =>
      await _channel.invokeMethod<bool>('takeLaunch') ?? false;

  @override
  Stream<void> get launches => _launches.stream;

  Future<void> _onCall(MethodCall call) async {
    if (call.method == 'launch') _launches.add(null);
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    unawaited(_launches.close());
  }
}

class NoHomeWidgetBridge implements HomeWidgetBridge {
  const NoHomeWidgetBridge();

  @override
  Future<void> publish(WidgetSummary summary) async {}

  @override
  Future<void> clear() async {}

  @override
  Future<bool> takeLaunch() async => false;

  @override
  Stream<void> get launches => const Stream.empty();
}

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>((ref) {
  if (defaultTargetPlatform != TargetPlatform.android) {
    return const NoHomeWidgetBridge();
  }
  final bridge = PlatformHomeWidgetBridge();
  ref.onDispose(bridge.dispose);
  return bridge;
});
