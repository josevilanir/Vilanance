import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../../theme/tokens.dart';

class AmountDisplay extends StatelessWidget {
  const AmountDisplay({required this.cents, super.key, this.errorText});

  final int cents;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final absCents = cents.abs();
    final isZero = absCents == 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            key: const Key('lancar-amount'),
            container: true,
            liveRegion: true,
            label: 'Valor, ${formatBrl(absCents)}',
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: r'R$ ',
                      style: text.titleLarge!.copyWith(
                        color: c.textVariant,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    TextSpan(
                      text: formatCents(absCents),
                      style: text.displayLarge!.copyWith(
                        color: isZero ? c.outline : c.text,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ),
          if (errorText case final message?) ...[
            const SizedBox(height: 4),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: text.bodySmall!.copyWith(color: c.danger),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
