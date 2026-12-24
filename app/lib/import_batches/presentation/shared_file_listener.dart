import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../security/application/app_lock.dart';
import '../../shell/routes.dart';
import '../data/statement_file.dart';
import '../data/statement_file_source.dart';
import 'receive_actions.dart';

/// Share sheet (T05): o arquivo que abriu o app e os que chegam com ele
/// aberto entram direto no recebimento.
///
/// Só depois do T00: com o app bloqueado o arquivo espera na fila e nada é
/// lido nem gravado até a pessoa se identificar.
class SharedFileListener extends ConsumerStatefulWidget {
  const SharedFileListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SharedFileListener> createState() => _SharedFileListenerState();
}

class _SharedFileListenerState extends ConsumerState<SharedFileListener> {
  StreamSubscription<StatementFile>? _subscription;
  late final AppLifecycleListener _lifecycle;
  final _waiting = <StatementFile>[];
  final _failures = <String>[];
  bool _receiving = false;

  @override
  void initState() {
    super.initState();
    final source = ref.read(statementFileSourceProvider);
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_drain()));
    _subscription = source.shared.listen(_enqueue, onError: _failed);
    ref.listenManual(appLockedProvider, (_, locked) {
      if (locked == false) unawaited(_drain());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final file = await source.takeShared();
        if (file != null) _enqueue(file);
      } catch (error, stack) {
        _failed(error, stack);
      }
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _enqueue(StatementFile file) {
    _waiting.add(file);
    unawaited(_drain());
  }

  bool get _inBackground => switch (WidgetsBinding.instance.lifecycleState) {
    AppLifecycleState.inactive ||
    AppLifecycleState.hidden ||
    AppLifecycleState.paused => true,
    _ => false,
  };

  bool get _canReceive =>
      mounted && !_inBackground && ref.read(appLockedProvider) == false;

  Future<void> _drain() async {
    _showFailures();
    if (_receiving) return;
    _receiving = true;
    try {
      while (_waiting.isNotEmpty && _canReceive) {
        await _receive(_waiting.removeAt(0));
      }
    } finally {
      _receiving = false;
    }
  }

  Future<void> _receive(StatementFile file) async {
    if (!mounted) return;
    final started = await ReceiveActions(context, ref).start(file);
    if (!started || !mounted) return;
    final router = GoRouter.of(context);
    final here =
        router.routerDelegate.currentConfiguration.last.matchedLocation;
    // O push só completa quando o recebimento fecha; não há o que esperar.
    if (here != Routes.receipt) unawaited(router.push(Routes.receipt));
  }

  void _failed(Object error, StackTrace stack) {
    final isExpected = error is StatementFileException;
    if (!isExpected) logReceiveError(error, stack);
    _failures.add(
      isExpected ? 'Não consegui abrir o arquivo: $error.' : openFailedMessage,
    );
    _showFailures();
  }

  void _showFailures() {
    if (_failures.isEmpty || !_canReceive) return;
    final messenger = ScaffoldMessenger.of(context);
    for (final message in _failures) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
    _failures.clear();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
