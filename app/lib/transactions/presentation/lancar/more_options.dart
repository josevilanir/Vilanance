import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/tokens.dart';
import '../../application/lancar_controller.dart';

/// T06 item 6, recolhido: descrição com sugestões (R9.9), parcelas (R9.7),
/// observação, entrada em vez de gasto e transferência própria.
class MoreOptions extends ConsumerStatefulWidget {
  const MoreOptions({required this.initialCategoryId, super.key});

  final String? initialCategoryId;

  @override
  ConsumerState<MoreOptions> createState() => _MoreOptionsState();
}

class _MoreOptionsState extends ConsumerState<MoreOptions> {
  bool _open = false;
  final _description = TextEditingController();

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _useSuggestion(String s, LancarController controller) {
    _description.text = s;
    controller.setDescription(s);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final provider = lancarControllerProvider(widget.initialCategoryId);
    final form = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final suggestions =
        ref.watch(descriptionSuggestionsProvider(form.description)).value ??
        const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Mais opções',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Icon(_open ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        ),
        const Divider(),
        if (_open) ...[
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
            _InstallmentsRow(
              cents: form.amountCents,
              value: form.installments,
              onChanged: controller.setInstallments,
            ),
          TextField(
            decoration: const InputDecoration(labelText: 'Observação'),
            onChanged: controller.setNote,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('É uma entrada'),
            value: form.income,
            onChanged: controller.setIncome,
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
        ],
      ],
    );
  }
}

class _InstallmentsRow extends StatelessWidget {
  const _InstallmentsRow({
    required this.cents,
    required this.value,
    required this.onChanged,
  });

  final int cents;
  final int value;
  final ValueChanged<int> onChanged;

  String _label(int n) {
    if (n == 1) return 'À vista';
    if (cents <= 0) return '${n}x';
    return '${n}x de ${formatBrl(splitIntoInstallments(cents, n).last.amountCents)}';
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        const Expanded(child: Text('Parcelas')),
        DropdownButton<int>(
          value: value,
          underline: const SizedBox.shrink(),
          items: [
            for (var n = 1; n <= 24; n++)
              DropdownMenuItem(value: n, child: Text(_label(n))),
          ],
          onChanged: (n) => onChanged(n ?? 1),
        ),
      ],
    ),
  );
}
