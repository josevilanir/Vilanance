import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../settings/application/settings_providers.dart';
import '../application/people_providers.dart';
import 'balance_text.dart';
import 'people_notice.dart';
import 'person_actions.dart';
import 'person_entry_tile.dart';
import 'person_header.dart';

class PersonScreen extends ConsumerStatefulWidget {
  const PersonScreen({required this.id, super.key});

  final String id;

  @override
  ConsumerState<PersonScreen> createState() => _PersonScreenState();
}

class _PersonScreenState extends ConsumerState<PersonScreen> {
  var _isBusy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      await action();
    } finally {
      _isBusy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = ref.watch(allPeopleProvider);
    final balances = ref.watch(personBalancesProvider);
    final entries = ref.watch(personEntriesProvider(widget.id));
    final discreet = ref.watch(discreetModeProvider);
    Widget page(Widget body) => Scaffold(appBar: AppBar(), body: body);
    if (people.hasError || balances.hasError || entries.hasError) {
      return page(
        const PeopleNotice('Não consegui ler os dados desta pessoa.'),
      );
    }
    final list = people.value;
    final byId = balances.value;
    final items = entries.value;
    if (list == null || byId == null || items == null) {
      return page(const Center(child: CircularProgressIndicator()));
    }
    final person = list.where((p) => p.id == widget.id).firstOrNull;
    if (person == null) {
      return page(const PeopleNotice('Pessoa não encontrada.'));
    }
    return _detail(person, byId[widget.id], items, discreet: discreet);
  }

  Widget _detail(
    PersonRow person,
    PersonBalance? found,
    List<PersonEntry> items, {
    required bool discreet,
  }) {
    final balance = found ?? PersonBalance.zero;
    final currentYear = ref.read(clockProvider)().year;
    return Scaffold(
      appBar: AppBar(
        title: Text(person.name),
        actions: [
          IconButton(
            tooltip: 'Renomear',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _run(() => renamePerson(context, person)),
          ),
          IconButton(
            tooltip: person.archived ? 'Reativar' : 'Arquivar',
            icon: Icon(
              person.archived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
            ),
            onPressed: () => _run(
              () => person.archived
                  ? unarchivePerson(context, ref, person)
                  : archivePerson(
                      context,
                      ref,
                      person,
                      balance,
                      discreet: discreet,
                    ),
            ),
          ),
        ],
      ),
      body: ListView.builder(
        padding: EdgeInsets.only(
          bottom: 32 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: items.length + 1,
        itemBuilder: (context, index) => index > 0
            ? PersonEntryTile(
                key: ValueKey(('person-entry', items[index - 1].entry.id)),
                item: items[index - 1],
                currentYear: currentYear,
                discreet: discreet,
              )
            : PersonHeader(
                lines: balanceLines(person.name, balance, discreet: discreet),
                isArchived: person.archived,
                isEmpty: items.isEmpty,
                onCharge: balance.dueCents > 0
                    ? () => _run(
                        () => chargePerson(
                          context,
                          ref,
                          person,
                          discreet: discreet,
                        ),
                      )
                    : null,
                onWaive: balance.totalCents > 0
                    ? () => _run(
                        () => waivePersonBalance(
                          context,
                          ref,
                          person,
                          balance,
                          discreet: discreet,
                        ),
                      )
                    : null,
              ),
      ),
    );
  }
}
