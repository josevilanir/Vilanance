import 'package:meta/meta.dart';

import '../calendar/calendar_date.dart';
import '../competence/competence.dart';
import '../installments/installment.dart';
import '../transactions/transaction_enums.dart';

/// Lançamento manual candidato à conciliação (R11.1).
@immutable
class ManualEntry {
  const ManualEntry({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amountCents,
    required this.status,
    required this.createdAt,
    required this.cleanDescription,
    this.categoryId,
    this.note,
    this.installment,
    this.installmentGroupId,
  });

  final String id;
  final String accountId;

  /// Data da compra.
  final DateTime date;
  final int amountCents;
  final ReconciliationStatus status;
  final DateTime createdAt;
  final String cleanDescription;
  final String? categoryId;
  final String? note;
  final Installment? installment;
  final String? installmentGroupId;

  /// Quando este manual deve aparecer num arquivo: a parcela `n` só é cobrada
  /// em `compra + (n − 1) meses` (R1.3).
  DateTime get expectedDate =>
      expectedChargeDate(date, installment: installment);
}

/// Lançamento importado do lote em staging.
@immutable
class ImportedEntry {
  const ImportedEntry({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amountCents,
    required this.originalDescription,
    required this.type,
    this.categoryId,
    this.installment,
    this.ownTransfer = false,
  });

  final String id;
  final String accountId;
  final DateTime date;
  final int amountCents;
  final String originalDescription;
  final TransactionType type;

  /// Categoria sugerida pelas regras (R7.1), usada para "Não lançado" (R11.9).
  final String? categoryId;
  final Installment? installment;
  final bool ownTransfer;
}

/// Período coberto pelo arquivo do lote (glossário: primeira à última data).
@immutable
class BatchPeriod {
  BatchPeriod(DateTime start, DateTime end)
    : start = start.dateOnly,
      end = end.dateOnly {
    if (this.end.isBefore(this.start)) {
      throw ArgumentError('período invertido: $start > $end');
    }
  }

  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) {
    final d = date.dateOnly;
    return !d.isBefore(start) && !d.isAfter(end);
  }

  bool isAfterEnd(DateTime date) => date.dateOnly.isAfter(end);
}

/// §4 Transaction.tipoPar.
enum PairKind { automatic, suggested, linked }

/// Avisos de um par que junta modos diferentes de parcelamento (R11.5).
enum PairWarning {
  /// "Lançado à vista, veio parcelado em Nx".
  launchedLumpSumCameInInstallments,

  /// Lançado parcelado, veio à vista.
  launchedInInstallmentsCameLumpSum,
}

@immutable
class ReconciliationPair {
  const ReconciliationPair({
    required this.manual,
    required this.imported,
    required this.kind,
    required this.dayDifference,
    required this.spendDifferenceCents,
    this.warning,
  });

  final ManualEntry manual;
  final ImportedEntry imported;
  final PairKind kind;
  final int dayDifference;

  /// Quanto o banco cobrou a mais (+) ou a menos (−) que o lançado, no valor
  /// comparável (parcela com parcela; total com total). "+ R$ 8,00" em F02.
  final int spendDifferenceCents;
  final PairWarning? warning;
}

/// Resultado da Etapa 3 (T05): as quatro seções e a linha de "aguardam".
@immutable
class ReconciliationResult {
  const ReconciliationResult({
    required this.pairs,
    required this.notFound,
    required this.stillAwaiting,
    required this.untouched,
    required this.notLaunched,
    required this.unmatchedImported,
  });

  final List<ReconciliationPair> pairs;

  /// R11.8: dentro do período e sem par; vira `notFound`.
  final List<ManualEntry> notFound;

  /// R11.8: depois do fim do período; continua `awaiting`.
  final List<ManualEntry> stillAwaiting;

  /// Antes do início do período: não é assunto deste lote, fica como está.
  final List<ManualEntry> untouched;

  /// R11.9: importados de categoria acompanhada sem par manual.
  final List<ImportedEntry> notLaunched;

  /// Todos os importados sem par (os "novos" da Etapa 4).
  final List<ImportedEntry> unmatchedImported;

  Iterable<ReconciliationPair> get automaticPairs =>
      pairs.where((p) => p.kind == PairKind.automatic);

  Iterable<ReconciliationPair> get suggestedPairs =>
      pairs.where((p) => p.kind == PairKind.suggested);
}
