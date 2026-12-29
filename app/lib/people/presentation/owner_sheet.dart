import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../settings/application/settings_providers.dart';
import '../application/owner_choice.dart';
import '../application/people_providers.dart';
import 'new_person_field.dart';
import 'pick_row.dart';
import 'split_editor.dart';

const _sheetHeightFactor = 0.85;
const _loadFailed = 'Não consegui carregar as pessoas.';

Future<OwnerChoice?> showOwnerSheet(
  BuildContext context, {
  required int amountCents,
  OwnerChoice current = const OwnerMine(),
  bool isIncome = false,
  bool isReceivable = false,
}) => showModalBottomSheet<OwnerChoice>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => _OwnerSheet(
    amountCents: amountCents,
    current: current,
    isIncome: isIncome,
    isReceivable: isReceivable,
  ),
);

class _OwnerSheet extends ConsumerStatefulWidget {
  const _OwnerSheet({
    required this.amountCents,
    required this.current,
    required this.isIncome,
    required this.isReceivable,
  });

  final int amountCents;
  final OwnerChoice current;
  final bool isIncome;
  final bool isReceivable;

  @override
  ConsumerState<_OwnerSheet> createState() => _OwnerSheetState();
}

class _OwnerSheetState extends ConsumerState<_OwnerSheet> {
  late var _isSplitting =
      !widget.isIncome &&
      (widget.current is OwnerEqualSplit || widget.current is OwnerCustom);

  void _finish(OwnerChoice choice) {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.pop(context, choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(allPeopleProvider);
    final discreet = ref.watch(discreetModeProvider);
    final marked = widget.current.personIds;
    final people = [
      for (final p in loaded.value ?? const <PersonRow>[])
        if (!p.archived || marked.contains(p.id)) p,
    ];
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(
        bottom: keyboard > 0 ? keyboard : media.padding.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: (media.size.height - keyboard) * _sheetHeightFactor,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (loaded.hasError)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(_loadFailed),
              ),
            Flexible(
              child: _isSplitting
                  ? SplitEditor(
                      amountCents: widget.amountCents,
                      current: widget.current,
                      people: people,
                      discreet: discreet,
                      onDone: _finish,
                      onBack: () => setState(() => _isSplitting = false),
                    )
                  : _OwnerList(
                      current: widget.current,
                      isIncome: widget.isIncome,
                      isReceivable: widget.isReceivable,
                      people: people,
                      onPick: _finish,
                      onSplit: () => setState(() => _isSplitting = true),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerList extends StatelessWidget {
  const _OwnerList({
    required this.current,
    required this.isIncome,
    required this.isReceivable,
    required this.people,
    required this.onPick,
    required this.onSplit,
  });

  final OwnerChoice current;
  final bool isIncome;
  final bool isReceivable;
  final List<PersonRow> people;
  final ValueChanged<OwnerChoice> onPick;
  final VoidCallback onSplit;

  String get _title {
    if (isReceivable) return 'Quem vai te pagar?';
    return isIncome ? 'De quem veio?' : 'De quem é essa compra?';
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(_title, style: Theme.of(context).textTheme.headlineSmall),
        ),
        if (!isReceivable)
          PickRow(
            label: isIncome ? 'De ninguém' : 'Minha',
            isSelected: current is OwnerMine,
            onTap: () => onPick(const OwnerMine()),
          ),
        for (final person in people)
          PickRow(
            key: ValueKey('owner-${person.id}'),
            label: person.name,
            isSelected: current == OwnerWhole(person.id),
            onTap: () => onPick(OwnerWhole(person.id)),
          ),
        NewPersonField(onCreated: (p) => onPick(OwnerWhole(p.id))),
        if (!isIncome && !isReceivable)
          PickRow(
            label: 'Dividir',
            icon: Icons.call_split_rounded,
            onTap: onSplit,
          ),
        const SizedBox(height: 16),
      ],
    ),
  );
}
