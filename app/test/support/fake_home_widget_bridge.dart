import 'dart:async';

import 'package:vilanance/home_widget/application/widget_summary.dart';
import 'package:vilanance/home_widget/data/home_widget_bridge.dart';

class FakeHomeWidgetBridge implements HomeWidgetBridge {
  final calls = <WidgetSummary?>[];
  final _launches = StreamController<void>.broadcast();

  Object? error;

  Completer<void>? pending;

  bool hasPendingLaunch = false;

  Object? takeError;

  void tapAdd() {
    hasPendingLaunch = true;
    _launches.add(null);
  }

  @override
  Future<void> publish(WidgetSummary summary) => _call(summary);

  @override
  Future<void> clear() => _call(null);

  @override
  Future<bool> takeLaunch() async {
    if (takeError case final error?) throw error;
    final launch = hasPendingLaunch;
    hasPendingLaunch = false;
    return launch;
  }

  @override
  Stream<void> get launches => _launches.stream;

  Future<void> _call(WidgetSummary? summary) async {
    calls.add(summary);
    if (pending case final pending?) await pending.future;
    if (error case final error?) throw error;
  }
}
