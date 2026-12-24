import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class BarTabs extends StatelessWidget {
  const BarTabs({required this.currentTab, required this.onTab, super.key});

  static const _height = 64.0;
  static const _radius = 32.0;
  static const _padding = 5.0;
  static const _gap = 4.0;
  static const _shadowAlpha = 0.08;
  static const _tabs = [
    (label: 'Início', on: Icons.home_rounded, off: Icons.home_outlined),
    (
      label: 'Extrato',
      on: Icons.receipt_long_rounded,
      off: Icons.receipt_long_outlined,
    ),
    (
      label: 'Ajustes',
      on: Icons.settings_rounded,
      off: Icons.settings_outlined,
    ),
  ];

  final int currentTab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      height: _height,
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: c.surface1,
        border: Border.all(color: c.divider),
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [
          if (isLight)
            BoxShadow(
              color: c.text.withValues(alpha: _shadowAlpha),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          spacing: _gap,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, tab) in _tabs.indexed)
              Expanded(
                child: BarTabItem(
                  label: tab.label,
                  icon: currentTab == i ? tab.on : tab.off,
                  selected: currentTab == i,
                  onTap: () => onTab(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Uma aba: pílula com ícone (cheio quando ativa) e rótulo.
class BarTabItem extends StatelessWidget {
  const BarTabItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  static const _radius = 26.0;
  static const _activeAlpha = 0.11;

  static const _maxLabelScale = 1.5;

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? c.primary : c.textVariant;
    final radius = BorderRadius.circular(_radius);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? c.primary.withValues(alpha: _activeAlpha)
            : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 2),
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: _maxLabelScale,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelMedium!.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O "+ Lançar", redondo, acima da barra.
class BarLaunchButton extends StatelessWidget {
  const BarLaunchButton({required this.onTap, super.key});

  static const _size = 64.0;
  static const _ringWidth = 4.0;
  static const _shadowAlpha = 0.32;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Lançar gasto ou entrada',
      onTap: onTap,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: c.primary.withValues(alpha: _shadowAlpha),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: c.primary,
          shape: CircleBorder(
            side: BorderSide(color: c.page, width: _ringWidth),
          ),
          child: InkWell(
            key: const Key('bottom-bar-launch'),
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: _size,
              child: Icon(Icons.add_rounded, size: 26, color: c.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
