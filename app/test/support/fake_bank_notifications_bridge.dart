import 'dart:async';

import 'package:vilanance/notification_suggestions/data/bank_notifications_bridge.dart';

class FakeBankNotificationsBridge implements BankNotificationsBridge {
  FakeBankNotificationsBridge({
    this.isSupported = true,
    this.enabled = false,
    this.granted = false,
  });

  final _arrivals = StreamController<void>.broadcast();
  final calls = <String>[];
  final queue = <QueuedNotice>[];

  @override
  final bool isSupported;
  bool enabled;
  bool granted;

  Object? statusError;
  Object? peekError;
  Object? ackError;
  Object? enableError;
  Object? openError;
  Completer<void>? peekGate;
  Completer<void>? enableGate;

  void arrive(QueuedNotice notice) {
    queue.add(notice);
    _arrivals.add(null);
  }

  @override
  Future<NotificationAccess> status() async {
    calls.add('status');
    if (statusError case final error?) throw error;
    return (enabled: enabled, granted: granted);
  }

  @override
  Future<void> setEnabled({required bool enabled}) async {
    calls.add('setEnabled:$enabled');
    if (enableGate case final gate?) await gate.future;
    if (enableError case final error?) throw error;
    this.enabled = enabled;
    if (!enabled) queue.clear();
  }

  @override
  Future<void> openSettings() => _open('openSettings');

  @override
  Future<void> openAppInfo() => _open('openAppInfo');

  Future<void> _open(String call) async {
    calls.add(call);
    if (openError case final error?) throw error;
  }

  @override
  Future<List<QueuedNotice>> peek() async {
    calls.add('peek');
    final notices = [...queue];
    if (peekGate case final gate?) await gate.future;
    if (peekError case final error?) throw error;
    return notices;
  }

  @override
  Future<void> ack(Set<String> ids) async {
    calls.add('ack');
    if (ackError case final error?) throw error;
    queue.removeWhere((n) => ids.contains(n.id));
  }

  @override
  Stream<void> get arrivals => _arrivals.stream;
}
