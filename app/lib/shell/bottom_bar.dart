import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'bottom_bar_items.dart';

/// Barra inferior: Início · Transações · [+ Lançar] · Receber · Ajustes
/// (spec §8). "+ Lançar" não é aba: é a ação do dia a dia, em destaque.
class VBottomBar extends StatelessWidget {
  const VBottomBar({
    required this.currentTab,
    required this.onTab,
    required this.onLaunch,
    super.key,
    this.receiveBadge = false,
  });

  /// Índice da aba (0 Início, 1 Transações, 2 Receber, 3 Ajustes).
  final int currentTab;
  final ValueChanged<int> onTab;
  final VoidCallback onLaunch;

  /// R4.8: há lote pendente.
  final bool receiveBadge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget tab(int index, String label, IconData on, IconData off) =>
        BarTabItem(
          label: label,
          icon: currentTab == index ? on : off,
          selected: currentTab == index,
          badge: index == 2 && receiveBadge,
          onTap: () => onTab(index),
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.page,
        border: Border(top: BorderSide(color: c.divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              tab(0, 'Início', Icons.home_rounded, Icons.home_outlined),
              tab(
                1,
                'Transações',
                Icons.receipt_long_rounded,
                Icons.receipt_long_outlined,
              ),
              BarLaunchItem(onTap: onLaunch),
              tab(
                2,
                'Receber',
                Icons.download_rounded,
                Icons.download_outlined,
              ),
              tab(
                3,
                'Ajustes',
                Icons.settings_rounded,
                Icons.settings_outlined,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
