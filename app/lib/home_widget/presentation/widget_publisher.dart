import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/widget_summary.dart';
import '../application/widget_summary_provider.dart';
import '../data/home_widget_bridge.dart';

class WidgetPublisher extends ConsumerStatefulWidget {
  const WidgetPublisher({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<WidgetPublisher> createState() => _WidgetPublisherState();
}

class _WidgetPublisherState extends ConsumerState<WidgetPublisher> {
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<void> _changes;
  Future<void> _queue = Future.value();
  ({WidgetSummary? summary})? _sent;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _enqueue(always: true));
    _changes = ref
        .read(widgetSummaryChangesProvider)
        .listen((_) => _enqueue(always: false));
    _enqueue(always: true);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_changes.cancel());
    super.dispose();
  }

  void _enqueue({required bool always}) {
    _queue = _queue.then((_) => _send(always: always));
  }

  Future<void> _send({required bool always}) async {
    if (!mounted) return;
    try {
      final summary = await ref.read(readWidgetSummaryProvider)();
      final next = (summary: summary);
      if (!mounted || (!always && next == _sent)) return;
      final bridge = ref.read(homeWidgetBridgeProvider);
      _sent = null;
      await (summary == null ? bridge.clear() : bridge.publish(summary));
      _sent = next;
    } catch (error, stack) {
      debugPrint('Falha ao atualizar o widget: ${error.runtimeType}\n$stack');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
