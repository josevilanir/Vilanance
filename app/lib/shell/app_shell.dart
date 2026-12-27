import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../home_widget/presentation/widget_launch_listener.dart';
import '../import_batches/presentation/shared_file_listener.dart';
import '../onboarding/presentation/start_action_listener.dart';
import '../transactions/application/transactions_list_providers.dart';
import '../transactions/presentation/lancar/lancar_sheet.dart';
import 'bottom_bar.dart';

/// Moldura das abas: o conteúdo da aba atual e a barra inferior. O "+ Lançar"
/// abre o T06 por cima de qualquer aba (R9.1).
class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  static const _statementTab = 1;

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final isSelecting =
        navigationShell.currentIndex == _statementTab &&
        ref.watch(selectionProvider.select((ids) => ids.isNotEmpty));
    return Scaffold(
      extendBody: true,
      body: StartActionListener(
        child: SharedFileListener(
          child: WidgetLaunchListener(child: navigationShell),
        ),
      ),
      bottomNavigationBar: isKeyboardOpen
          ? null
          : VBottomBar(
              currentTab: navigationShell.currentIndex,
              showLaunch: !isSelecting,
              onTab: (i) => navigationShell.goBranch(
                i,
                initialLocation: i == navigationShell.currentIndex,
              ),
              onLaunch: () => showLancarSheet(context),
            ),
    );
  }
}
