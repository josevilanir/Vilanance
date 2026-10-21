import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// T05: Receber · Leitura · Conciliar · Revisar · Confirmar.
const wizardSteps = ['Receber', 'Leitura', 'Conciliar', 'Revisar', 'Confirmar'];

/// Nome da etapa [step] (1 a 5).
String wizardStepName(int step) => wizardSteps[step.clamp(1, 5) - 1];

/// Indicador de progresso do wizard: um traço por etapa, cheio até a atual.
/// Com [labels], o nome de cada etapa embaixo (a atual em destaque).
class WizardProgress extends StatelessWidget {
  const WizardProgress({required this.step, super.key, this.labels = false});

  final int step;
  final bool labels;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme.labelSmall!;
    return Row(
      children: [
        for (var i = 1; i <= wizardSteps.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 3,
                    color: i <= step ? c.primary : c.divider,
                  ),
                  if (labels) ...[
                    const SizedBox(height: 6),
                    Text(
                      wizardSteps[i - 1],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.copyWith(
                        color: i == step
                            ? c.primary
                            : (i < step ? c.text : c.textVariant),
                        fontWeight: i == step ? FontWeight.w600 : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
