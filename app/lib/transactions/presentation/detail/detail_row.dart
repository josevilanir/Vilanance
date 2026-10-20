import 'package:flutter/material.dart';

import '../../../theme/tokens.dart';

/// Uma linha do T04: rótulo pequeno em cima, valor embaixo. Editável mostra
/// o lápis (ou o [trailing]); somente leitura mostra o cadeado.
class DetailRow extends StatelessWidget {
  const DetailRow({
    required this.label,
    required this.value,
    super.key,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  /// Nulo = somente leitura.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: text.labelMedium!.copyWith(color: c.textVariant),
                    ),
                    Row(
                      children: [
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 8),
                        ],
                        Flexible(child: Text(value, style: text.bodyLarge)),
                      ],
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: text.labelMedium!.copyWith(color: c.textVariant),
                      ),
                  ],
                ),
              ),
              trailing ??
                  Icon(
                    onTap == null
                        ? Icons.lock_outline_rounded
                        : Icons.edit_outlined,
                    size: 20,
                    color: onTap == null ? c.textVariant : c.primary,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
