import 'package:flutter/material.dart';

import '../theme/tokens.dart';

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
    Widget tab(int index, String label, IconData on, IconData off) => _TabItem(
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
              _LaunchItem(onTap: onLaunch),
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

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final labelStyle = Theme.of(context).textTheme.labelMedium!.copyWith(
      color: selected ? c.text : c.textVariant,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
    );
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: badge ? '$label, recebimento pendente' : label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 32,
                decoration: BoxDecoration(
                  color: selected ? c.surface2 : Colors.transparent,
                  borderRadius: BorderRadius.circular(VRadius.pill),
                ),
                child: Badge(
                  isLabelVisible: badge,
                  smallSize: 8,
                  backgroundColor: c.primary,
                  child: Icon(
                    icon,
                    size: 24,
                    color: selected ? c.text : c.textVariant,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(label, style: labelStyle, maxLines: 1),
            ],
          ),
        ),
      ),
    );
  }
}

class _LaunchItem extends StatelessWidget {
  const _LaunchItem({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Lançar gasto',
        excludeSemantics: true,
        child: InkWell(
          key: const Key('bottom-bar-launch'),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 32,
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(VRadius.pill),
                ),
                child: Icon(Icons.add_rounded, size: 24, color: c.onPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'Lançar',
                style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  color: c.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
