import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef NotificationAccess = ({bool enabled, bool granted});

const _maxEpochMillis = 8640000000000000;

@immutable
class QueuedNotice {
  const QueuedNotice({
    required this.id,
    required this.key,
    required this.package,
    required this.title,
    required this.text,
    required this.postedAt,
  });

  static QueuedNotice? tryParse(Object? raw) {
    if (raw case {
      'id': final String id,
      'key': final String key,
      'package': final String package,
      'title': final String title,
      'text': final String text,
      'postedAt': final int postedAt,
    } when postedAt.abs() <= _maxEpochMillis) {
      return QueuedNotice(
        id: id,
        key: key,
        package: package,
        title: title,
        text: text,
        postedAt: DateTime.fromMillisecondsSinceEpoch(postedAt, isUtc: true),
      );
    }
    return null;
  }

  final String id;
  final String key;
  final String package;
  final String title;
  final String text;
  final DateTime postedAt;
}

abstract interface class BankNotificationsBridge {
  bool get isSupported;

  Future<NotificationAccess> status();

  Future<void> setEnabled({required bool enabled});

  Future<void> openSettings();

  Future<void> openAppInfo();

  Future<List<QueuedNotice>> peek();

  Future<void> ack(Set<String> ids);

  Stream<void> get arrivals;
}

class PlatformBankNotificationsBridge implements BankNotificationsBridge {
  PlatformBankNotificationsBridge() {
    _channel.setMethodCallHandler(_onCall);
  }

  static const _channel = MethodChannel('vilanance/bank_notifications');
  final _arrivals = StreamController<void>.broadcast();

  @override
  bool get isSupported => true;

  @override
  Future<NotificationAccess> status() async {
    final raw = await _channel.invokeMapMethod<String, Object?>('status');
    return (enabled: raw?['enabled'] == true, granted: raw?['granted'] == true);
  }

  @override
  Future<void> setEnabled({required bool enabled}) =>
      _channel.invokeMethod<void>('setEnabled', {'enabled': enabled});

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  @override
  Future<void> openAppInfo() => _channel.invokeMethod<void>('openAppInfo');

  @override
  Future<List<QueuedNotice>> peek() async {
    final raw = await _channel.invokeListMethod<Object?>('peek') ?? const [];
    return raw.map(QueuedNotice.tryParse).nonNulls.toList();
  }

  @override
  Future<void> ack(Set<String> ids) =>
      _channel.invokeMethod<void>('ack', {'ids': ids.toList()});

  @override
  Stream<void> get arrivals => _arrivals.stream;

  Future<void> _onCall(MethodCall call) async {
    if (call.method == 'arrived') _arrivals.add(null);
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    unawaited(_arrivals.close());
  }
}

class NoBankNotificationsBridge implements BankNotificationsBridge {
  const NoBankNotificationsBridge();

  @override
  bool get isSupported => false;

  @override
  Future<NotificationAccess> status() async => (enabled: false, granted: false);

  @override
  Future<void> setEnabled({required bool enabled}) async {}

  @override
  Future<void> openSettings() async {}

  @override
  Future<void> openAppInfo() async {}

  @override
  Future<List<QueuedNotice>> peek() async => const [];

  @override
  Future<void> ack(Set<String> ids) async {}

  @override
  Stream<void> get arrivals => const Stream.empty();
}

final bankNotificationsBridgeProvider = Provider<BankNotificationsBridge>((
  ref,
) {
  if (defaultTargetPlatform != TargetPlatform.android) {
    return const NoBankNotificationsBridge();
  }
  final bridge = PlatformBankNotificationsBridge();
  ref.onDispose(bridge.dispose);
  return bridge;
});
