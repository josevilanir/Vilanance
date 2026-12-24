import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dates.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../application/coverage_providers.dart';

class CoverageList extends ConsumerWidget {
  const CoverageList({required this.onReceive, super.key});

  final ValueChanged<String>? onReceive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accountCoverageProvider);
    final coverage = state.value ?? const [];
    final onReceive = this.onReceive;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Cobertura'),
        if (state.hasError)
          _Notice(
            'Não consegui ler a cobertura das contas.',
            color: context.colors.warning,
          )
        else if (state.hasValue && coverage.isEmpty)
          _Notice(
            'Nenhuma conta do banco ainda. Ela é criada no primeiro '
            'recebimento.',
            color: context.colors.textVariant,
          ),
        for (final (:account, :coveredUntil) in coverage)
          ListTile(
            title: Text(account.name),
            subtitle: Text(
              coveredUntil == null
                  ? 'Nada recebido ainda'
                  : 'Recebido até ${dayMonth(coveredUntil)}',
            ),
            trailing: onReceive == null
                ? null
                : TextButton(
                    onPressed: () => onReceive(account.id),
                    child: const Text('Receber'),
                  ),
          ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.message, {required this.color});

  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Text(message, style: TextStyle(color: color)),
  );
}
