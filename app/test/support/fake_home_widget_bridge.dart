import 'dart:async';

import 'package:vilanance/home_widget/application/widget_summary.dart';
import 'package:vilanance/home_widget/data/home_widget_bridge.dart';

class FakeHomeWidgetBridge implements HomeWidgetBridge {
  final calls = <WidgetSummary?>[];

  Object? error;

  Completer<void>? pending;

  @override
  Future<void> publish(WidgetSummary summary) => _call(summary);

  @override
  Future<void> clear() => _call(null);

  Future<void> _call(WidgetSummary? summary) async {
    calls.add(summary);
    if (pending case final pending?) await pending.future;
    if (error case final error?) throw error;
  }
}
