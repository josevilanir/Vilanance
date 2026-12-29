import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/amount_display.dart';
import '../../transactions/presentation/lancar/amount_keypad.dart';

const percentTooSmallMessage =
    'Valor pequeno demais para um teto em percentual: '
    'o mínimo é 0,01% das entradas.';

Future<int?> showLimitKeypad(
  BuildContext context, {
  required String name,
  required int? currentCents,
  required int? percentBaseCents,
  required bool discreet,
}) => showModalBottomSheet<int>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _LimitKeypadSheet(
    name: name,
    currentCents: currentCents,
    percentBaseCents: percentBaseCents,
    discreet: discreet,
  ),
);

class _LimitKeypadSheet extends StatefulWidget {
  const _LimitKeypadSheet({
    required this.name,
    required this.currentCents,
    required this.percentBaseCents,
    required this.discreet,
  });

  final String name;
  final int? currentCents;
  final int? percentBaseCents;
  final bool discreet;

  @override
  State<_LimitKeypadSheet> createState() => _LimitKeypadSheetState();
}

class _LimitKeypadSheetState extends State<_LimitKeypadSheet> {
  int _cents = 0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall!.copyWith(color: context.colors.textVariant);
    final current = widget.currentCents;
    final base = widget.percentBaseCents;
    final tooSmall =
        base != null && _cents > 0 && !canBePercentOf(_cents, base);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Limite de ${widget.name}', style: text.titleLarge),
                if (current != null)
                  Text(
                    'Limite atual: '
                    '${formatBrl(current, discreet: widget.discreet)}',
                    style: muted,
                  ),
                if (tooSmall)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      percentTooSmallMessage,
                      style: text.bodySmall!.copyWith(
                        color: context.colors.danger,
                      ),
                    ),
                  )
                else if (base != null && !widget.discreet && _cents > 0)
                  Text(
                    '= ${formatBasisPoints(basisPointsOf(_cents, base)!)} '
                    'das entradas',
                    style: muted,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          AmountDisplay(cents: _cents),
          const SizedBox(height: 8),
          AmountKeypad(
            cents: _cents,
            showsSaveAndNew: false,
            onChanged: (cents) => setState(() => _cents = cents),
            onSave: _cents > 0 && !tooSmall
                ? () => Navigator.pop(context, _cents)
                : null,
            onSaveAndNew: null,
          ),
        ],
      ),
    );
  }
}
