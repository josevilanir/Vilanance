import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shell/routes.dart';
import '../data/statement_file.dart';
import '../data/statement_file_source.dart';
import 'receive_actions.dart';

/// Share sheet (T05): o arquivo que abriu o app e os que chegam com ele
/// aberto entram direto no wizard (Etapa 1 → 2).
///
/// O bloqueio antes de processar o arquivo (T00) é da Fase 4.
class SharedFileListener extends ConsumerStatefulWidget {
  const SharedFileListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SharedFileListener> createState() => _SharedFileListenerState();
}

class _SharedFileListenerState extends ConsumerState<SharedFileListener> {
  StreamSubscription<StatementFile>? _subscription;

  @override
  void initState() {
    super.initState();
    final source = ref.read(statementFileSourceProvider);
    _subscription = source.shared.listen(_receive, onError: _failed);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final file = await source.takeShared();
        if (file != null) await _receive(file);
      } on StatementFileException catch (e) {
        _failed(e);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _receive(StatementFile file) async {
    if (!mounted) return;
    final started = await ReceiveActions(context, ref).start(file);
    if (!started || !mounted) return;
    final router = GoRouter.of(context);
    final here = router.routerDelegate.currentConfiguration.uri.path;
    // O push só completa quando o wizard fecha; não há o que esperar.
    if (here != Routes.receipt) unawaited(router.push(Routes.receipt));
  }

  void _failed(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Não consegui abrir o arquivo: $error.')),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
