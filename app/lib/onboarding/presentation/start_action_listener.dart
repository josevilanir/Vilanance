import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shell/routes.dart';
import '../../transactions/presentation/lancar/lancar_sheet.dart';
import '../application/onboarding_controller.dart';

/// T01 passo 5: ao sair do onboarding, abre o T06 ou o T05 por cima do
/// Início. Fica no shell porque a rota do onboarding some no redirecionamento.
class StartActionListener extends ConsumerStatefulWidget {
  const StartActionListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<StartActionListener> createState() =>
      _StartActionListenerState();
}

class _StartActionListenerState extends ConsumerState<StartActionListener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final action = ref.read(pendingStartActionProvider.notifier).take();
      switch (action) {
        case StartAction.lancar:
          unawaited(showLancarSheet(context));
        case StartAction.receive:
          unawaited(context.push(Routes.receipt));
        case null:
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
