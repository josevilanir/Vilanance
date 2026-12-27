import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/widget_summary.dart';

abstract interface class HomeWidgetBridge {
  Future<void> publish(WidgetSummary summary);

  Future<void> clear();
}

class PlatformHomeWidgetBridge implements HomeWidgetBridge {
  const PlatformHomeWidgetBridge();

  static const _channel = MethodChannel('vilanance/home_widget');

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
}

class NoHomeWidgetBridge implements HomeWidgetBridge {
  const NoHomeWidgetBridge();

  @override
  Future<void> publish(WidgetSummary summary) async {}

  @override
  Future<void> clear() async {}
}

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>(
  (ref) => defaultTargetPlatform == TargetPlatform.android
      ? const PlatformHomeWidgetBridge()
      : const NoHomeWidgetBridge(),
);
