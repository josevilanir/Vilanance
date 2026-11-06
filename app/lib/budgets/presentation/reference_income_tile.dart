import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_providers.dart';
import '../../settings/application/settings_service.dart';
import '../../theme/input_dialogs.dart';
import '../../theme/money_input.dart';

/// T12: a renda de referência, base dos tetos em % enquanto o mês não tem
/// entradas (R10.3). No modo discreto (R13.5), o diálogo mostraria o valor em
/// claro: com renda informada, o toque só avisa.
class ReferenceIncomeTile extends ConsumerWidget {
  const ReferenceIncomeTile({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, int? current) async {
    final typed = await showTextInputDialog(
      context,
      title: 'Renda de referência',
      label: 'Base para tetos em %',
      initial: current == null ? '' : formatCents(current),
      keyboardType: TextInputType.number,
      inputFormatters: [CentsInputFormatter()],
    );
    if (typed == null) return;
    await ref
        .read(settingsServiceProvider)
        .setReferenceIncome(parseCents(typed));
  }

  void _askToLeaveDiscreetMode(BuildContext context) =>
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Desligue o modo discreto para editar a renda.'),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final income = ref.watch(settingsProvider).value?.referenceIncomeCents;
    final discreet = ref.watch(discreetModeProvider);
    return ListTile(
      leading: const Icon(Icons.payments_outlined),
      title: const Text('Renda de referência'),
      subtitle: Text(
        income == null
            ? 'Não informada'
            : formatBrl(income, discreet: discreet),
      ),
      onTap: discreet && income != null
          ? () => _askToLeaveDiscreetMode(context)
          : () => _edit(context, ref, income),
    );
  }
}
