import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../theme/v_card.dart';
import 'goal_ring.dart';
import 'goal_sheet.dart';
import 'unbroken_brl.dart';

class GoalCard extends StatelessWidget {
  const GoalCard({
    required this.netCents,
    required this.goalCents,
    required this.discreet,
    super.key,
  });

  static const _ringSize = 184.0;
  static const _ringStroke = 18.0;

  final int netCents;
  final int? goalCents;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final progress = goalProgress(netCents, goalCents);
    void edit() =>
        showGoalSheet(context, currentCents: goalCents, discreet: discreet);
    return VCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Meta do mês',
            style: text.titleMedium!.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          if (progress == null) ...[
            Text(
              'Escolha quanto quer guardar por mês e acompanhe o anel fechar.',
              style: text.bodyMedium!.copyWith(
                color: context.colors.textVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: edit, child: const Text('Definir meta')),
          ] else ...[
            Center(
              child: GoalRing(
                progress: discreet ? null : progress,
                size: _ringSize,
                strokeWidth: _ringStroke,
                child: discreet
                    ? Icon(
                        Icons.savings_outlined,
                        size: 40,
                        color: context.colors.textVariant,
                      )
                    : Text(
                        '${(progress * 100).floor()}%',
                        style: text.headlineLarge,
                      ),
              ),
            ),
            const SizedBox(height: 16),
            _GoalStatus(
              netCents: netCents,
              goalCents: goalCents!,
              discreet: discreet,
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: edit, child: const Text('Mudar meta')),
          ],
        ],
      ),
    );
  }
}

class _GoalStatus extends StatelessWidget {
  const _GoalStatus({
    required this.netCents,
    required this.goalCents,
    required this.discreet,
  });

  final int netCents;
  final int goalCents;
  final bool discreet;

  String _amount(int cents) => unbrokenBrl(cents, discreet: discreet);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final isReached = netCents >= goalCents;
    final saved = _amount(netCents < 0 ? 0 : netCents);
    final goal = _amount(goalCents);
    final detail = switch (netCents) {
      < 0 => 'Você resgatou ${_amount(-netCents)} a mais do que aplicou.',
      _ when isReached => 'Meta do mês cumprida',
      _ => 'Faltam ${_amount(goalCents - netCents)}',
    };
    return Column(
      children: [
        Text(
          '$saved de $goal',
          textAlign: TextAlign.center,
          style: text.titleMedium,
        ),
        if (!discreet)
          Text(
            detail,
            textAlign: TextAlign.center,
            style: text.bodyMedium!.copyWith(
              color: isReached ? c.positive : c.textVariant,
            ),
          ),
      ],
    );
  }
}
