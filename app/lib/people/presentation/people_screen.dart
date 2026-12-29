import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../database/app_database.dart';
import '../../settings/application/settings_providers.dart';
import '../../shell/routes.dart';
import '../../theme/components.dart';
import '../../transactions/presentation/lancar/receivable_shortcut.dart';
import '../application/people_providers.dart';
import 'balance_text.dart';
import 'people_notice.dart';

const _emptyText =
    'Ninguém por aqui ainda.\n\nToque em "Adicionar" para lançar o que alguém '
    'vai te pagar. Se a compra já está no Extrato, abra o lançamento e toque '
    'em "De quem é".';

class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final people = ref.watch(allPeopleProvider);
    final balances = ref.watch(personBalancesProvider);
    final discreet = ref.watch(discreetModeProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pessoas'),
        actions: [
          if (people.value?.isNotEmpty ?? false)
            TextButton(
              onPressed: () => addReceivable(context),
              child: const Text(
                'Adicionar',
                semanticsLabel: addReceivableLabel,
              ),
            ),
        ],
      ),
      body: switch ((people, balances)) {
        _ when people.hasError || balances.hasError => const PeopleNotice(
          'Não consegui ler as pessoas.',
        ),
        (AsyncValue(value: final list?), AsyncValue(value: final byId?)) =>
          list.isEmpty
              ? PeopleNotice(
                  _emptyText,
                  action: FilledButton(
                    onPressed: () => addReceivable(context),
                    child: const Text(
                      'Adicionar',
                      semanticsLabel: addReceivableLabel,
                    ),
                  ),
                )
              : _PeopleList(people: list, balances: byId, discreet: discreet),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _PeopleList extends StatelessWidget {
  const _PeopleList({
    required this.people,
    required this.balances,
    required this.discreet,
  });

  final List<PersonRow> people;
  final Map<String, PersonBalance> balances;
  final bool discreet;

  PersonBalance _of(PersonRow p) => balances[p.id] ?? PersonBalance.zero;

  bool _isAside(PersonRow p) =>
      _of(p).isSettled || (p.archived && !_of(p).hasDebt);

  @override
  Widget build(BuildContext context) {
    final open = [
      for (final p in people)
        if (!_isAside(p)) p,
    ];
    final aside = [
      for (final p in people)
        if (_isAside(p)) p,
    ];
    Widget tile(PersonRow p) => _PersonTile(
      key: ValueKey(('person', p.id)),
      person: p,
      lines: balanceLines(p.name, _of(p), discreet: discreet),
    );
    return ListView(
      padding: EdgeInsets.only(
        bottom: 32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        for (final p in open) tile(p),
        if (aside.isNotEmpty) const Overline('Sem dívida', height: 40),
        for (final p in aside) tile(p),
      ],
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, required this.lines, super.key});

  final PersonRow person;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final details = [...lines.skip(1), if (person.archived) 'Arquivada'];
    return ListTile(
      title: Text(lines.first),
      subtitle: details.isEmpty ? null : Text(details.join('\n')),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push(Routes.person(person.id)),
    );
  }
}
