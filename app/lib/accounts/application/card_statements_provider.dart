import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/database_provider.dart';

/// T08 detalhe do cartão: uma fatura recebida, com o total lido e o impresso.
@immutable
class CardStatement {
  const CardStatement({
    required this.referenceMonth,
    required this.readTotalCents,
    required this.printedTotalCents,
  });

  final YearMonth referenceMonth;
  final int readTotalCents;

  /// Digitado na conferência do total; nulo se a pessoa não informou.
  final int? printedTotalCents;

  /// Impresso menos lido; nulo sem total impresso.
  int? get differenceCents => switch (printedTotalCents) {
    null => null,
    final printed => printed - readTotalCents,
  };
}

/// Faturas do cartão com lote confirmado, da mais recente para a mais antiga.
/// Vem direto do banco (ver `tasks/lessons.md`).
final cardStatementsProvider = StreamProvider.autoDispose
    .family<List<CardStatement>, String>((ref, accountId) async* {
      final statements = ref.watch(statementsRepositoryProvider);
      final transactions = ref.watch(transactionsRepositoryProvider);
      Future<List<CardStatement>> read() async => [
        for (final s in await statements.confirmedFor(accountId))
          CardStatement(
            referenceMonth: s.referenceMonth,
            printedTotalCents: s.printedTotalCents,
            readTotalCents: statementReadTotalCents([
              for (final t in await transactions.confirmedInStatement(s.id))
                (type: t.type, amountCents: t.amountCents),
            ]),
          ),
      ];

      yield await read();
      await for (final _ in statements.watchStatementInputs()) {
        yield await read();
      }
    });
