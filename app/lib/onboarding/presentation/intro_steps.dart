import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../security/application/app_lock.dart';
import '../../security/data/device_authenticator.dart';
import '../../theme/tokens.dart';
import '../application/onboarding_controller.dart';

/// Título e texto de apoio no topo de cada passo do T01.
class StepHeading extends StatelessWidget {
  const StepHeading(this.title, this.body, {super.key});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.headlineLarge),
        const SizedBox(height: 8),
        Text(
          body,
          style: text.bodyMedium!.copyWith(color: context.colors.textVariant),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// T01 passo 1: boas-vindas e ativar biometria (pode pular). R13.1.
class WelcomeStep extends ConsumerStatefulWidget {
  const WelcomeStep({super.key});

  @override
  ConsumerState<WelcomeStep> createState() => _WelcomeStepState();
}

class _WelcomeStepState extends ConsumerState<WelcomeStep> {
  String? _problem;

  Future<void> _toggle(bool enable) async {
    final controller = ref.read(onboardingControllerProvider.notifier);
    if (!enable) return controller.setBiometrics(enabled: false);
    final outcome = await ref.read(appLockProvider.notifier).confirmIdentity();
    if (!mounted) return;
    setState(
      () => _problem = switch (outcome) {
        AuthOutcome.unavailable =>
          'Configure um bloqueio de tela no aparelho para usar a biometria.',
        AuthOutcome.lockedOut =>
          'Muitas tentativas. Espere um pouco e tente de novo.',
        _ => null,
      },
    );
    controller.setBiometrics(enabled: outcome == AuthOutcome.success);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = ref.watch(
      onboardingControllerProvider.select((d) => d.biometrics),
    );
    final problem = _problem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StepHeading(
          'Todos os seus gastos, em todos os seus bancos, em um lugar só.',
          'Receba a fatura ou o extrato dos seus bancos e lance à mão o que '
              'você quer controlar. O app confere tudo e nada conta duas '
              'vezes.\n\nNenhum dado sai do seu aparelho.',
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pedir biometria ao abrir'),
          subtitle: const Text('Dá para mudar depois em Ajustes.'),
          value: enabled,
          onChanged: _toggle,
        ),
        if (problem != null)
          Text(
            problem,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: context.colors.danger),
          ),
      ],
    );
  }
}
