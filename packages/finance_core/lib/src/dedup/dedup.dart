import 'package:meta/meta.dart';

import '../calendar/calendar_date.dart';
import '../installments/installment.dart';
import '../merchants/bank_descriptor.dart';
import '../merchants/merchant_normalizer.dart';

/// Lançamento importado visto pela deduplicação (R5).
@immutable
class DedupCandidate {
  const DedupCandidate({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amountCents,
    required this.description,
    this.installment,
  });

  final String id;
  final String accountId;
  final DateTime date;
  final int amountCents;
  final String description;
  final Installment? installment;
}

enum DedupFlag {
  none,

  /// R5.3: mesma impressão digital de um importado confirmado; vem desmarcado.
  alreadyExists,

  /// R5.4: mesma conta e valor, até 1 dia, descrição diferente; vem marcado.
  possibleDuplicate,
}

/// R5.2: conta + data + valor + descrição normalizada + número da parcela.
String dedupFingerprint(DedupCandidate c) {
  final date = c.date.dateOnly.toIso8601String().substring(0, 10);
  final description = normalizeDescription(c.description);
  return '${c.accountId}|$date|${c.amountCents}|$description|'
      '${c.installment?.number ?? ''}';
}

/// R5.3–R5.5: marca cada item de [incoming] contra os importados confirmados
/// em [existing]. Só compara a mesma conta. Duas linhas idênticas legítimas
/// (dois ingressos iguais) só viram "Já existe" se o banco já tiver duas.
Map<String, DedupFlag> classifyDuplicates({
  required Iterable<DedupCandidate> incoming,
  required Iterable<DedupCandidate> existing,
}) {
  final available = <String, int>{};
  for (final e in existing) {
    final key = dedupFingerprint(e);
    available[key] = (available[key] ?? 0) + 1;
  }
  final existingList = existing.toList();
  final flags = <String, DedupFlag>{};
  final claimed = <String>{};

  for (final item in incoming) {
    final key = dedupFingerprint(item);
    final remaining = available[key] ?? 0;
    if (remaining > 0) {
      available[key] = remaining - 1;
      flags[item.id] = DedupFlag.alreadyExists;
    } else if (_sameStampedPurchase(item, existingList, claimed)
        case final match?) {
      claimed.add(match.id);
      flags[item.id] = DedupFlag.alreadyExists;
    } else if (existingList.any((e) => _isPossibleDuplicate(item, e))) {
      flags[item.id] = DedupFlag.possibleDuplicate;
    } else {
      flags[item.id] = DedupFlag.none;
    }
  }
  return flags;
}

const _maxStampedDaysApart = 7;

/// R4.11: compra do BB confirmada quando o app ainda usava a data do banco.
DedupCandidate? _sameStampedPurchase(
  DedupCandidate item,
  List<DedupCandidate> existing,
  Set<String> claimed,
) {
  final description = normalizeDescription(item.description);
  if (!hasPurchaseStamp(description)) return null;
  for (final e in existing) {
    final daysApart = e.date.daysApart(item.date);
    if (!claimed.contains(e.id) &&
        e.accountId == item.accountId &&
        e.amountCents == item.amountCents &&
        daysApart > 0 &&
        daysApart <= _maxStampedDaysApart &&
        normalizeDescription(e.description) == description) {
      return e;
    }
  }
  return null;
}

bool _isPossibleDuplicate(DedupCandidate a, DedupCandidate b) =>
    a.accountId == b.accountId &&
    a.amountCents == b.amountCents &&
    a.date.daysApart(b.date) <= 1 &&
    normalizeDescription(a.description) != normalizeDescription(b.description);
