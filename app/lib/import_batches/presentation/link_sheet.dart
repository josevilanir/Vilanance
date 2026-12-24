import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../application/batch_reconciliation_service.dart';
import '../application/staged_batch.dart';
import 'reconcile_texts.dart';

const _linkFailed = 'Não consegui vincular.';
const _emptyList = 'Nenhum gasto deste arquivo pode ser vinculado.';
const _minTouchHeight = 48.0;
const _sheetHeightFactor = 0.7;

Future<void> showLinkSheet(
  BuildContext context, {
  required String batchId,
  required TransactionRow manual,
  required List<StagedPair> candidates,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) =>
      _LinkSheet(batchId: batchId, manual: manual, candidates: candidates),
);

class _LinkSheet extends ConsumerStatefulWidget {
  const _LinkSheet({
    required this.batchId,
    required this.manual,
    required this.candidates,
  });

  final String batchId;
  final TransactionRow manual;
  final List<StagedPair> candidates;

  @override
  ConsumerState<_LinkSheet> createState() => _LinkSheetState();
}

class _LinkSheetState extends ConsumerState<_LinkSheet> {
  var _busy = false;

  Future<void> _link(StagedPair candidate) async {
    if (_busy) return;
    _busy = true;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    try {
      await ref
          .read(batchReconciliationServiceProvider)
          .link(
            batchId: widget.batchId,
            importedId: candidate.imported.id,
            manualId: widget.manual.id,
          );
    } on Object catch (error, stack) {
      debugPrint('Falha ao vincular: ${error.runtimeType}\n$stack');
      messenger.showSnackBar(const SnackBar(content: Text(_linkFailed)));
    }
    if (route?.isCurrent ?? false) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final discreet = ref.watch(discreetModeProvider);
    final candidates = widget.candidates;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * _sheetHeightFactor,
      ),
      child: CustomScrollView(
        shrinkWrap: true,
        slivers: [
          SliverToBoxAdapter(
            child: _LaunchedHeader(manual: widget.manual, discreet: discreet),
          ),
          if (candidates.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(_emptyList),
              ),
            )
          else
            SliverList.builder(
              itemCount: candidates.length,
              itemBuilder: (context, index) => _CandidateTile(
                key: ValueKey(candidates[index].imported.id),
                pair: candidates[index],
                discreet: discreet,
                onTap: () => _link(candidates[index]),
              ),
            ),
          SliverToBoxAdapter(
            child: SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
          ),
        ],
      ),
    );
  }
}

class _LaunchedHeader extends StatelessWidget {
  const _LaunchedHeader({required this.manual, required this.discreet});

  final TransactionRow manual;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Qual destes é o gasto?', style: text.headlineSmall),
          const SizedBox(height: 8),
          Text(manual.cleanDescription, style: text.titleSmall),
          Text(
            'Lançado ${formatBrl(manual.amountCents.abs(), discreet: discreet)}'
            ' em ${dayMonth(manual.purchaseDate)}',
            style: text.bodySmall!.copyWith(color: c.textVariant),
          ),
        ],
      ),
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({
    required this.pair,
    required this.discreet,
    required this.onTap,
    super.key,
  });

  final StagedPair pair;
  final bool discreet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    final imported = pair.imported;
    final warning = pairWarningText(pair.pair);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minTouchHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(imported.cleanDescription, style: text.bodyLarge),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 12,
                    runSpacing: 2,
                    children: [
                      Text(
                        '${dayMonth(imported.purchaseDate)} · '
                        '${formatBrl(imported.amountCents.abs(), discreet: discreet)}',
                        style: text.bodyMedium!.copyWith(color: c.textVariant),
                      ),
                      if (!discreet)
                        Text(
                          differenceText(pair.pair.spendDifferenceCents),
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
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
