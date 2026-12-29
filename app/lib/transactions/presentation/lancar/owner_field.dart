import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/app_database.dart';
import '../../../people/application/owner_choice.dart';
import '../../../people/application/people_providers.dart';
import '../../../people/presentation/owner_sheet.dart';
import '../../../people/presentation/owner_text.dart';
import '../../../settings/application/settings_providers.dart';
import '../../application/lancar_controller.dart';
import 'context_pills.dart';

const ownerTooSmallMessage = 'O valor é pequeno demais para dividir.';

class OwnerPill extends ConsumerWidget {
  const OwnerPill({required this.args, super.key});

  final LancarArgs args;

  String _value(WidgetRef ref, LancarForm form) => ownerText(
    form.owner,
    amountCents: form.ownerFits ? -form.amountCents : 0,
    people: ref.watch(allPeopleProvider).value ?? const <PersonRow>[],
    discreet: ref.watch(discreetModeProvider),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = lancarControllerProvider(args);
    final form = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final isMine = form.owner is OwnerMine;
    final value = isMine ? 'Minha' : _value(ref, form);

    return ContextPill(
      key: const Key('lancar-owner'),
      label: isMine ? 'De quem é: $value' : value,
      semanticsLabel: 'De quem é: $value',
      icon: Icons.person_outline_rounded,
      highlighted: !isMine,
      onTap: () async {
        final picked = await showOwnerSheet(
          context,
          amountCents: -form.amountCents,
          current: form.owner,
        );
        if (picked != null && context.mounted) controller.setOwner(picked);
      },
    );
  }
}
