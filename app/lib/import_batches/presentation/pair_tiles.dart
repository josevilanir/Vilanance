import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../application/batch_reconciliation_service.dart';
import '../application/staged_batch.dart';
import 'reconcile_texts.dart';

const _unlinkFailed = 'Não consegui desfazer o vínculo.';

/// "Precisam de confirmação" (R11.3/R11.5): o que foi lançado ao lado do que veio do
/// banco, com a diferença destacada. "Unir" vem pré-selecionado.
class SuggestedPairCard extends ConsumerWidget {
  const SuggestedPairCard({required this.pair, super.key});

  final StagedPair pair;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PairCard(
      pair: pair,
      action: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: false, label: Text('Unir')),
          ButtonSegment(value: true, label: Text('São gastos diferentes')),
        ],
        selected: {pair.declined},
        onSelectionChanged: (s) => ref
            .read(batchReconciliationServiceProvider)
            .setPairDeclined(pair.imported.id, declined: s.single),
      ),
    );
  }
}

class LinkedPairCard extends ConsumerStatefulWidget {
  const LinkedPairCard({required this.pair, super.key});

  final StagedPair pair;

  @override
  ConsumerState<LinkedPairCard> createState() => _LinkedPairCardState();
}

class _LinkedPairCardState extends ConsumerState<LinkedPairCard> {
  var _busy = false;

  Future<void> _unlink() async {
    if (_busy) return;
    _busy = true;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(batchReconciliationServiceProvider)
          .unlink(widget.pair.imported.id);
    } on Object catch (error, stack) {
      debugPrint('Falha ao desfazer o vínculo: ${error.runtimeType}\n$stack');
      messenger.showSnackBar(const SnackBar(content: Text(_unlinkFailed)));
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PairCard(
      pair: widget.pair,
      action: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _unlink,
          child: const Text('Desfazer vínculo'),
        ),
      ),
    );
  }
}

class _PairCard extends ConsumerWidget {
  const _PairCard({required this.pair, required this.action});

  final StagedPair pair;
  final Widget action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final discreet = ref.watch(discreetModeProvider);
    final p = pair.pair;
    final warning = pairWarningText(p);
    String side(String label, int cents, DateTime date) =>
        '$label ${formatBrl(cents.abs(), discreet: discreet)} em '
        '${dayMonth(date)}';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: c.surface1,
        borderRadius: BorderRadius.circular(VRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(pair.manual.cleanDescription, style: text.titleSmall),
          const SizedBox(height: 4),
          Text(
            side('Lançado', pair.manual.amountCents, pair.manual.purchaseDate),
          ),
          Text(
            '${side('Fatura', pair.imported.amountCents, pair.imported.purchaseDate)}'
            ' · ${pair.imported.originalDescription}',
          ),
          const SizedBox(height: 4),
          Text(
            discreet ? '' : differenceText(p.spendDifferenceCents),
            style: text.bodyMedium!.copyWith(
              color: c.warning,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (warning != null)
            Text(
              warning,
              style: text.bodySmall!.copyWith(color: c.textVariant),
            ),
          const SizedBox(height: 8),
          action,
        ],
      ),
    );
  }
}

/// "Unidos automaticamente" (R11.2): um par unido automaticamente, com "Separar".
class AutomaticPairTile extends ConsumerWidget {
  const AutomaticPairTile({required this.pair, super.key});

  final StagedPair pair;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discreet = ref.watch(discreetModeProvider);
    final service = ref.read(batchReconciliationServiceProvider);
    return ListTile(
      title: Text(pair.manual.cleanDescription),
      subtitle: Text(
        '${dayMonth(pair.manual.purchaseDate)} · '
        '${formatBrl(pair.manual.amountCents.abs(), discreet: discreet)}'
        '${pair.declined ? ' · separado' : ''}',
      ),
      trailing: TextButton(
        onPressed: () =>
            service.setPairDeclined(pair.imported.id, declined: !pair.declined),
        child: Text(pair.declined ? 'Unir' : 'Separar'),
      ),
    );
  }
}
