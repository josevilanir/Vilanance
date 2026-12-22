import 'package:meta/meta.dart';

import '../calendar/calendar_date.dart';
import '../calendar/year_month.dart';

/// Uma conta importável vista pela cobertura (R12).
@immutable
class CoverageAccount {
  const CoverageAccount({
    required this.id,
    required this.createdAt,
    this.coveredUntil,
    this.importable = true,
    this.archived = false,
  });

  final String id;
  final DateTime createdAt;

  /// R12.1: maior `periodEnd` entre os lotes confirmados; nula sem nenhum.
  final DateTime? coveredUntil;
  final bool importable;
  final bool archived;
}

/// Lote confirmado, para calcular a cobertura.
@immutable
class ConfirmedBatchPeriod {
  const ConfirmedBatchPeriod(this.accountId, this.periodEnd);

  final String accountId;
  final DateTime periodEnd;
}

/// R12.1: cobertura por conta.
Map<String, DateTime> coverageByAccount(
  Iterable<ConfirmedBatchPeriod> batches,
) {
  final result = <String, DateTime>{};
  for (final b in batches) {
    final end = b.periodEnd.dateOnly;
    final current = result[b.accountId];
    if (current == null || end.isAfter(current)) result[b.accountId] = end;
  }
  return result;
}

/// Status do mês no Início (T02).
enum MonthStatus { inProgress, partial, complete }

/// R12.3: "Falta a fatura do Nubank de novembro para fechar os dias 26 a 31".
@immutable
class MissingCoverage {
  const MissingCoverage(this.accountId, this.from, this.to);

  final String accountId;
  final DateTime from;
  final DateTime to;
}

@immutable
class MonthCompleteness {
  const MonthCompleteness(
    this.status,
    this.missing, {
    required this.accountCount,
  });

  final MonthStatus status;
  final List<MissingCoverage> missing;
  final int accountCount;
}

/// R12.2–R12.5.
MonthCompleteness monthCompleteness(
  YearMonth month, {
  required DateTime today,
  required Iterable<CoverageAccount> accounts,
}) {
  final missing = <MissingCoverage>[];
  var accountCount = 0;
  for (final account in accounts) {
    if (!account.importable || account.archived) continue;
    final covered = account.coveredUntil;
    if (covered == null) {
      // R12.5: sem nenhum lote, não bloqueia meses anteriores à criação.
      if (month.lastDay.isBefore(account.createdAt.dateOnly)) continue;
      accountCount++;
      missing.add(MissingCoverage(account.id, month.firstDay, month.lastDay));
      continue;
    }
    accountCount++;
    if (month.isCoveredBy(covered)) continue;
    final nextDay = covered.dateOnly.add(const Duration(days: 1));
    final from = nextDay.isAfter(month.firstDay) ? nextDay : month.firstDay;
    missing.add(MissingCoverage(account.id, from, month.lastDay));
  }

  // R12.4: o mês atual (ou futuro) está sempre "Em andamento".
  final current = YearMonth.of(today);
  final status = !month.isBefore(current)
      ? MonthStatus.inProgress
      : missing.isEmpty
      ? MonthStatus.complete
      : MonthStatus.partial;
  return MonthCompleteness(status, missing, accountCount: accountCount);
}
