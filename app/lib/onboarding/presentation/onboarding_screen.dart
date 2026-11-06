import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/tokens.dart';
import '../application/onboarding_controller.dart';
import 'accounts_step.dart';
import 'intro_steps.dart';

/// T01 Onboarding: três passos na primeira execução. Nada é gravado até o
/// passo 3; o app sai daqui sozinho quando o onboarding fica feito.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 3;
  int _step = 0;
  bool _saving = false;

  void _go(int step) => setState(() => _step = step);

  Future<void> _finish(StartAction? next) async {
    setState(() => _saving = true);
    try {
      await ref.read(onboardingControllerProvider.notifier).finish(next);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não consegui salvar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountsReady = ref.watch(
      onboardingControllerProvider.select(
        (d) => d.accounts.every((a) => a.isComplete),
      ),
    );
    final canContinue = _step != 1 || accountsReady;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(
              value: (_step + 1) / _steps,
              backgroundColor: context.colors.divider,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                children: [
                  switch (_step) {
                    0 => const WelcomeStep(),
                    1 => const AccountsStep(),
                    _ => _DoneStep(saving: _saving, onFinish: _finish),
                  },
                ],
              ),
            ),
            if (_step < _steps - 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Row(
                  children: [
                    if (_step > 0)
                      TextButton(
                        onPressed: () => _go(_step - 1),
                        child: const Text('Voltar'),
                      ),
                    const Spacer(),
                    FilledButton(
                      key: const Key('onboarding-next'),
                      // O tema estica o botão na largura toda; aqui ele divide
                      // a linha com o "Voltar".
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(120, 48),
                      ),
                      onPressed: canContinue ? () => _go(_step + 1) : null,
                      child: Text(_step == 0 ? 'Começar' : 'Continuar'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// T01 passo 3: os dois caminhos com o mesmo peso.
class _DoneStep extends StatelessWidget {
  const _DoneStep({required this.saving, required this.onFinish});

  final bool saving;
  final ValueChanged<StartAction?> onFinish;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const StepHeading(
        'Pronto',
        'Traga a fatura ou o extrato de um banco, ou lance um gasto quando '
            'ele acontecer. Comece por onde preferir.',
      ),
      FilledButton(
        onPressed: saving ? null : () => onFinish(StartAction.receive),
        child: const Text('Receber fatura ou extrato'),
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: saving ? null : () => onFinish(StartAction.lancar),
        child: const Text('Lançar um gasto'),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: saving ? null : () => onFinish(null),
        child: const Text('Depois'),
      ),
    ],
  );
}
