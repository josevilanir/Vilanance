import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../people/application/owner_choice.dart';
import '../../people/application/people_providers.dart';
import '../../people/presentation/owner_actions.dart';
import '../../people/presentation/owner_text.dart';
import '../../settings/application/settings_providers.dart';

const _labelMaxLines = 3;
const _iconSize = 18.0;
const reviewChipPadding = EdgeInsets.symmetric(vertical: 8);

class ReviewOwnerChip extends ConsumerWidget {
  const ReviewOwnerChip({required this.row, this.inherited, super.key});

  final TransactionRow row;

  final List<PersonShare>? inherited;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final written = ref.watch(batchSharesProvider(row.batchId!)).value;
    final people = ref.watch(allPeopleProvider).value;
    final discreet = ref.watch(discreetModeProvider);
    final isIncome = isIncomeRow(row);
    final shown =
        written?[row.id] ??
        (row.sharesOneOff ? null : inherited) ??
        const <PersonShare>[];
    final isReady = written != null && people != null;
    return ActionChip(
      tooltip: isIncome ? 'De quem veio' : 'De quem é',
      label: ReviewChipLabel(
        leading: const Icon(Icons.person_outline_rounded, size: _iconSize),
        text: isReady
            ? ownerText(
                OwnerChoice.fromShares(shown, row.amountCents),
                amountCents: row.amountCents,
                people: people,
                isIncome: isIncome,
                discreet: discreet,
              )
            : '—',
      ),
      labelPadding: EdgeInsets.zero,
      padding: reviewChipPadding,
      onPressed: isReady
          ? () => chooseOwner(context, ref, row, shown: shown)
          : null,
    );
  }
}

class ReviewChipLabel extends StatelessWidget {
  const ReviewChipLabel({required this.text, this.leading, super.key});

  final String text;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading case final leading?) ...[leading, const SizedBox(width: 8)],
        Flexible(child: Text(text, softWrap: true, maxLines: _labelMaxLines)),
      ],
    ),
  );
}
