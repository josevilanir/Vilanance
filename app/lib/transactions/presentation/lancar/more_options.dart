import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/tokens.dart';
import '../../application/lancar_controller.dart';
import 'installments_row.dart';
import 'owner_field.dart';

class MoreOptions extends ConsumerStatefulWidget {
  const MoreOptions({required this.args, super.key});

  final LancarArgs args;

  @override
  ConsumerState<MoreOptions> createState() => _MoreOptionsState();
}

class _MoreOptionsState extends ConsumerState<MoreOptions> {
  late final _description = TextEditingController(
    text: ref.read(lancarControllerProvider(widget.args)).description,
  );
  late final _note = TextEditingController(
    text: ref.read(lancarControllerProvider(widget.args)).note,
  );

  @override
  void dispose() {
    _description.dispose();
    _note.dispose();
    super.dispose();
  }

  void _useSuggestion(String s, LancarController controller) {
    _description.text = s;
    controller.setDescription(s);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final provider = lancarControllerProvider(widget.args);
    final form = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final suggestions =
        ref.watch(descriptionSuggestionsProvider(form.description)).value ??
        const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('lancar-description'),
          controller: _description,
          decoration: const InputDecoration(labelText: 'Descrição'),
          textCapitalization: TextCapitalization.sentences,
          onChanged: controller.setDescription,
        ),
        Wrap(
          spacing: 4,
          children: [
            for (final s in suggestions.where((s) => s != form.description))
              TextButton(
                onPressed: () => _useSuggestion(s, controller),
                child: Text(s),
              ),
          ],
        ),
        if (!form.income)
          InstallmentsRow(
            cents: form.amountCents,
            value: form.installments,
            onChanged: controller.setInstallments,
          ),
        TextField(
          key: const Key('lancar-note'),
          controller: _note,
          decoration: const InputDecoration(labelText: 'Observação'),
          onChanged: controller.setNote,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Transferência entre minhas contas'),
          subtitle: Text(
            'Não conta como gasto nem como entrada',
            style: TextStyle(color: c.textVariant),
          ),
          value: form.ownTransfer,
          onChanged: controller.setOwnTransfer,
        ),
        if (!form.income && !form.ownTransfer) OwnerField(args: widget.args),
      ],
    );
  }
}
