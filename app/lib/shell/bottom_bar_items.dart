import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Uma aba: pílula com ícone (cheio quando ativa) e rótulo.
class BarTabItem extends StatelessWidget {
  const BarTabItem({
    super.key,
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

/// O "+ Lançar" central, sempre em destaque.
class BarLaunchItem extends StatelessWidget {
  const BarLaunchItem({required this.onTap, super.key});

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
