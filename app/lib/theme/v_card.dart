import 'package:flutter/material.dart';

import 'tokens.dart';

class VCard extends StatelessWidget {
  const VCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final light = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface1,
        border: Border.all(color: c.divider),
        borderRadius: BorderRadius.circular(VRadius.card),
        boxShadow: light
            ? [
                BoxShadow(
                  color: c.text.withValues(alpha: 0.04),
                  offset: const Offset(0, 1),
                  blurRadius: 2,
                ),
                BoxShadow(
                  color: c.text.withValues(alpha: 0.06),
                  offset: const Offset(0, 10),
                  blurRadius: 28,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}
