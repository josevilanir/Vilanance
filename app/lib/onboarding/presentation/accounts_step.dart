import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/tokens.dart';
import '../application/onboarding_controller.dart';
import '../application/onboarding_service.dart';
import 'intro_steps.dart';

/// T01 passo 3: as contas que vão receber fatura ou extrato. A Carteira já
/// existe.
class AccountsStep extends ConsumerWidget {
  const AccountsStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(
      onboardingControllerProvider.select((d) => d.accounts),
    );
    final controller = ref.read(onboardingControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StepHeading(
          'Suas contas',
          'Marque onde você tem conta ou cartão. Nos cartões, informe os dias '
              'de fechamento e vencimento da fatura.',
        ),
        for (final preset in accountPresets) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(preset.name),
            value: chosen.any((a) => a.name == preset.name),
            onChanged: (on) =>
                controller.toggleAccount(preset, selected: on ?? false),
          ),
          for (final a in chosen.where(
            (a) => a.name == preset.name && a.isCard,
          ))
            _CardDays(account: a),
        ],
        const SizedBox(height: 16),
        Text(
          'A Carteira (dinheiro) já vem criada. Ela não é conferida em fatura.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall!.copyWith(color: context.colors.textVariant),
        ),
      ],
    );
  }
}

class _CardDays extends ConsumerWidget {
  const _CardDays({required this.account});

  final AccountChoice account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(onboardingControllerProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(left: 48, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: _DayField(
              key: Key('${account.name}-fechamento'),
              label: 'Fecha dia',
              initial: account.closingDay,
              onChanged: (day) => controller.setDays(
                account.name,
                closingDay: day,
                dueDay: account.dueDay,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _DayField(
              key: Key('${account.name}-vencimento'),
              label: 'Vence dia',
              initial: account.dueDay,
              onChanged: (day) => controller.setDays(
                account.name,
                closingDay: account.closingDay,
                dueDay: day,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayField extends StatelessWidget {
  const _DayField({
    required this.label,
    required this.initial,
    required this.onChanged,
    super.key,
  });

  final String label;
  final int? initial;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: initial?.toString(),
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
    ],
    decoration: InputDecoration(labelText: label),
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (v) {
      final day = int.tryParse(v ?? '');
      return day == null || day < 1 || day > 31 ? 'De 1 a 31' : null;
    },
    onChanged: (v) => onChanged(int.tryParse(v)),
  );
}
