import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Rodapé das etapas do wizard: ação principal e, opcional, uma secundária.
class WizardFooter extends StatelessWidget {
  const WizardFooter({
    required this.primary,
    required this.onPrimary,
    super.key,
    this.secondary,
    this.onSecondary,
  });

  final String primary;

  /// Nulo desabilita (enquanto grava).
  final VoidCallback? onPrimary;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.divider)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            if (secondary != null) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: onSecondary,
                  child: Text(secondary!),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton(onPressed: onPrimary, child: Text(primary)),
            ),
          ],
        ),
      ),
    ),
  );
}
