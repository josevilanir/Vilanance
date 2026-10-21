import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/tokens.dart';
import '../application/app_lock.dart';
import 'lock_screen.dart';

/// Põe o T00 por cima do app inteiro (R13.1) e conta o tempo em segundo plano
/// para rebloquear (R13.2). O app por baixo continua montado, fora da tela:
/// ao desbloquear a pessoa volta para a última tela, com o que estava aberto.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final lock = ref.read(appLockProvider.notifier);
    _lifecycle = AppLifecycleListener(onHide: lock.hidden, onShow: lock.shown);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(appLockedProvider);
    ref.listen(appLockedProvider, (_, next) {
      // O teclado de um campo aberto por baixo não fica por cima do T00.
      if (next ?? true) FocusManager.instance.primaryFocus?.unfocus();
    });
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: locked != false, child: widget.child),
        if (locked == true)
          const LockScreen()
        else if (locked == null)
          ColoredBox(color: context.colors.page),
      ],
    );
  }
}
