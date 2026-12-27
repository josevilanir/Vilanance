import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../security/application/app_lock.dart';
import '../../settings/application/settings_providers.dart';
import '../../transactions/presentation/lancar/lancar_sheet.dart';
import '../data/home_widget_bridge.dart';

class WidgetLaunchListener extends ConsumerStatefulWidget {
  const WidgetLaunchListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<WidgetLaunchListener> createState() =>
      _WidgetLaunchListenerState();
}

class _WidgetLaunchListenerState extends ConsumerState<WidgetLaunchListener> {
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<void> _launches;
  bool _isPending = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_take()));
    _launches = ref
        .read(homeWidgetBridgeProvider)
        .launches
        .listen((_) => unawaited(_take()));
    ref.listenManual(appLockedProvider, (_, locked) {
      if (locked == false) unawaited(_take());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_take()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_launches.cancel());
    super.dispose();
  }

  bool get _isInForeground => switch (WidgetsBinding.instance.lifecycleState) {
    null || AppLifecycleState.resumed => true,
    _ => false,
  };

  Future<void> _take() async {
    if (!mounted) return;
    if (await _takeLaunch(ref.read(homeWidgetBridgeProvider))) {
      _isPending = true;
    }
    _open();
  }

  void _open() {
    if (!_isPending || !mounted || !_isInForeground) return;
    if (ref.read(appLockedProvider) != false) return;
    _isPending = false;
    final isOnboarded =
        ref.read(settingsProvider).value?.onboardingDone ?? false;
    if (!isOnboarded || ref.read(openLancarSheetsProvider).isAnyOpen) return;
    unawaited(showLancarSheet(context));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class WidgetLaunchDiscarder extends ConsumerStatefulWidget {
  const WidgetLaunchDiscarder({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<WidgetLaunchDiscarder> createState() =>
      _WidgetLaunchDiscarderState();
}

class _WidgetLaunchDiscarderState extends ConsumerState<WidgetLaunchDiscarder> {
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<void> _launches;

  @override
  void initState() {
    super.initState();
    final bridge = ref.read(homeWidgetBridgeProvider);
    void discard() => unawaited(_takeLaunch(bridge));
    _lifecycle = AppLifecycleListener(onResume: discard);
    _launches = bridge.launches.listen((_) => discard());
    discard();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_launches.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<bool> _takeLaunch(HomeWidgetBridge bridge) async {
  try {
    return await bridge.takeLaunch();
  } catch (error, stack) {
    debugPrint('Falha ao ler o pedido do widget: ${error.runtimeType}\n$stack');
    return false;
  }
}
