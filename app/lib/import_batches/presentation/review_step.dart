import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/lancar_sheet.dart';
import '../application/receive_service.dart';
import '../application/review_filter.dart';
import '../application/wizard_providers.dart';
import 'added_manuals.dart';
import 'review_tile.dart';
import 'wizard_footer.dart';

/// Etapa 4 — Revisar: corrigir só o necessário nos lançamentos novos (os
/// que não vieram de par). "Esqueceu algo?" adiciona um manual ao lote
/// (R4.10).
class ReviewStep extends ConsumerStatefulWidget {
  const ReviewStep({required this.batch, super.key});

  final ImportBatchRow batch;

  @override
  ConsumerState<ReviewStep> createState() => _ReviewStepState();
}

class _ReviewStepState extends ConsumerState<ReviewStep> {
  var _filter = ReviewFilter.all;

  @override
  Widget build(BuildContext context) {
    final staged = ref.watch(stagedBatchProvider(widget.batch.id)).value;
    if (staged == null) return const Center(child: CircularProgressIndicator());
    final known = ref.watch(knownMerchantsProvider).value ?? const <String>{};
    final rows = reviewRows(staged);
    final shown = [
      for (final r in rows)
        if (matchesReview(r, _filter, known)) r,
    ];
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    final uncategorized = rows.where(
      (r) => r.includedInBatch && r.categoryId == null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text('Revisar', style: text.headlineSmall),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (final f in ReviewFilter.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(
                            '${f.label} '
                            '${rows.where((r) => matchesReview(r, f, known)).length}',
                          ),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      ),
                  ],
                ),
              ),
              if (uncategorized.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    'Itens sem categoria vão para “Outros” ao confirmar.',
                    style: text.bodySmall!.copyWith(color: c.textVariant),
                  ),
                ),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Nada neste filtro.'),
                ),
              for (final r in shown)
                ReviewTile(
                  key: ValueKey(r.id),
                  row: r,
                  isNew: !known.contains(
                    normalizeDescription(r.cleanDescription),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () =>
                        showLancarSheet(context, batchId: widget.batch.id),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Esqueceu algo? Adicionar lançamento'),
                  ),
                ),
              ),
              if (staged.addedManuals.isNotEmpty) ...[
                const SectionHeader('Adicionados agora'),
                AddedManuals(rows: staged.addedManuals),
              ],
            ],
          ),
        ),
        WizardFooter(
          primary: 'Continuar',
          onPrimary: () =>
              ref.read(receiveServiceProvider).setStep(widget.batch.id, 5),
        ),
      ],
    );
  }
}
