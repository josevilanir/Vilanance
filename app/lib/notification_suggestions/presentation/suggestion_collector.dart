import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/suggestion_intake.dart';
import '../data/bank_notifications_bridge.dart';

class SuggestionCollector extends ConsumerStatefulWidget {
  const SuggestionCollector({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SuggestionCollector> createState() =>
      _SuggestionCollectorState();
}

class _SuggestionCollectorState extends ConsumerState<SuggestionCollector> {
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<void> _arrivals;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _collect);
    _arrivals = ref
        .read(bankNotificationsBridgeProvider)
        .arrivals
        .listen((_) => _collect());
    _collect();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_arrivals.cancel());
    super.dispose();
  }

  Future<void> _collect() async {
    try {
      await ref.read(suggestionIntakeProvider).collect();
    } catch (error, stack) {
      debugPrint('Falha ao coletar as sugestões: ${error.runtimeType}\n$stack');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
