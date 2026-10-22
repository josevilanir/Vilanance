import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../import_batches/application/import_batch_providers.dart';
import '../import_batches/presentation/shared_file_listener.dart';
import '../onboarding/presentation/start_action_listener.dart';
import '../transactions/presentation/lancar/lancar_sheet.dart';
import 'bottom_bar.dart';

/// Moldura das abas: o conteúdo da aba atual e a barra inferior. O "+ Lançar"
/// abre o T06 por cima de qualquer aba (R9.1).
class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(stagingBatchProvider).value != null;
    return Scaffold(
      body: StartActionListener(
        child: SharedFileListener(child: navigationShell),
      ),
      bottomNavigationBar: VBottomBar(
        currentTab: navigationShell.currentIndex,
        receiveBadge: pending,
        onTab: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
        onLaunch: () => showLancarSheet(context),
      ),
    );
  }
}
