import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

/// Para **escolher** de quem é a compra: só as ativas.
final activePeopleProvider = StreamProvider<List<PersonRow>>(
  (ref) => ref.watch(peopleRepositoryProvider).watchActive(),
);

/// Para **mostrar** o que já foi dividido: arquivada continua com o nome.
final allPeopleProvider = StreamProvider<List<PersonRow>>(
  (ref) => ref.watch(peopleRepositoryProvider).watchAll(),
);

/// As partes de um lançamento; reemite quando mudam.
final transactionSharesProvider = StreamProvider.autoDispose
    .family<List<PersonShare>, String>(
      (ref, transactionId) =>
          ref.watch(peopleRepositoryProvider).watchSharesOf(transactionId),
    );

final sharesByTransactionProvider =
    StreamProvider.autoDispose<Map<String, List<PersonShare>>>(
      (ref) => ref
          .watch(peopleRepositoryProvider)
          .watchShareEntries()
          .map((entries) => {for (final e in entries) e.entry.id: e.shares}),
    );

final batchSharesProvider = StreamProvider.autoDispose
    .family<Map<String, List<PersonShare>>, String>(
      (ref, batchId) =>
          ref.watch(peopleRepositoryProvider).watchSharesOfBatch(batchId),
    );

/// R19.3: quanto cada pessoa deve; sem parte nenhuma aparece com zero.
final owedByPersonProvider = StreamProvider<Map<String, int>>((ref) {
  final people = ref.watch(peopleRepositoryProvider);
  return people.watchShareEntries().asyncMap((entries) async {
    final owed = owedByPerson(entries);
    for (final p in await people.all()) {
      owed.putIfAbsent(p.id, () => 0);
    }
    return owed;
  });
});

@immutable
class PersonEntry {
  const PersonEntry(this.entry, this.shareCents);

  final LedgerEntry entry;
  final int shareCents;
}

/// R19.3: os lançamentos da dívida da pessoa, do mais novo ao mais antigo.
final personEntriesProvider = StreamProvider.autoDispose
    .family<List<PersonEntry>, String>(
      (ref, personId) => ref
          .watch(peopleRepositoryProvider)
          .watchShareEntries()
          .map(
            (entries) =>
                [
                  for (final e in entries)
                    if (sideOf(e.entry) != LedgerSide.excluded)
                      for (final s in e.shares)
                        if (s.personId == personId)
                          PersonEntry(e.entry, s.amountCents),
                ]..sort((a, b) {
                  final byDate = b.entry.purchaseDate.compareTo(
                    a.entry.purchaseDate,
                  );
                  return byDate != 0
                      ? byDate
                      : a.entry.id.compareTo(b.entry.id);
                }),
          ),
    );
