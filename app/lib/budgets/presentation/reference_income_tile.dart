import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_providers.dart';
import '../../settings/application/settings_service.dart';
import '../../theme/input_dialogs.dart';
import '../../theme/money_input.dart';

/// T12: a renda de referência, base dos tetos em % enquanto o mês não tem
/// entradas (R10.3).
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
    final cents = parseCents(typed);
    await ref
        .read(settingsServiceProvider)
        .setReferenceIncome(cents == 0 ? null : cents);
  }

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
      onTap: () => _edit(context, ref, income),
    );
  }
}
