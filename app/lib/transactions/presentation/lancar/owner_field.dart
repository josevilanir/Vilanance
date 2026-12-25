import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/app_database.dart';
import '../../../people/application/people_providers.dart';
import '../../../people/presentation/owner_sheet.dart';
import '../../../people/presentation/owner_text.dart';
import '../../../settings/application/settings_providers.dart';
import '../../../theme/tokens.dart';
import '../../application/lancar_controller.dart';

const ownerTooSmallMessage = 'O valor é pequeno demais para dividir.';

class OwnerField extends ConsumerWidget {
  const OwnerField({required this.args, super.key});

  final LancarArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = lancarControllerProvider(args);
    final form = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final people = ref.watch(allPeopleProvider).value ?? const <PersonRow>[];
    final discreet = ref.watch(discreetModeProvider);
    final value = form.ownerFits
        ? ownerText(
            form.owner,
            amountCents: -form.amountCents,
            people: people,
            discreet: discreet,
          )
        : ownerTooSmallMessage;

    return ListTile(
      key: const Key('lancar-owner'),
      contentPadding: EdgeInsets.zero,
      title: const Text('De quem é'),
      subtitle: Text(
        value,
        style: TextStyle(
          color: form.ownerFits
              ? context.colors.textVariant
              : context.colors.danger,
        ),
      ),
      trailing: const Icon(Icons.expand_more_rounded),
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
