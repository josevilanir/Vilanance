import '../calendar/calendar_date.dart';
import '../transactions/transaction_enums.dart';
import 'pair_outcome.dart';
import 'reconciliation_models.dart';

/// R11.3: tolerância de data para par sugerido.
const maxSuggestedDayDifference = 3;

/// R11.3: tolerância de valor — 10% do lançado ou R$ 5,00, o que for maior.
const minAmountToleranceCents = 500;
const amountTolerancePercent = 10;

/// R11: concilia os importados de um lote com os manuais abertos.
///
/// Determinístico: gera todas as arestas possíveis (R11.2/R11.3/R11.5), ordena
/// por menor diferença de data, depois de valor, depois manual mais antigo
/// (R11.4), e casa gulosamente um-para-um. Par exato sempre vence, porque tem
/// diferença zero nas duas chaves.
ReconciliationResult reconcile({
  required List<ImportedEntry> imported,
  required List<ManualEntry> manuals,
  required BatchPeriod period,
  required Set<String> trackedCategoryIds,
}) {
  // R11.1/R11.12: só manuais abertos; Carteira chega com status `none`.
  final open = manuals.where((m) => m.status.isOpen).toList();
  final edges = <_Edge>[];
  for (var i = 0; i < imported.length; i++) {
    for (final manual in open) {
      final edge = _evaluate(manual, imported[i], i);
      if (edge != null) edges.add(edge);
    }
  }
  edges.sort(_byPreference);

  final pairedManuals = <String>{};
  final pairedImported = <String>{};
  final pairs = <ReconciliationPair>[];
  for (final edge in edges) {
    final pair = edge.pair;
    if (pairedManuals.contains(pair.manual.id) ||
        pairedImported.contains(pair.imported.id)) {
      continue;
    }
    pairedManuals.add(pair.manual.id);
    pairedImported.add(pair.imported.id);
    pairs.add(pair);
  }

  final notFound = <ManualEntry>[];
  final stillAwaiting = <ManualEntry>[];
  final untouched = <ManualEntry>[];
  for (final manual in open.where((m) => !pairedManuals.contains(m.id))) {
    switch (unpairedOutcome(manual, period)) {
      case ReconciliationStatus.awaiting:
        stillAwaiting.add(manual);
      case ReconciliationStatus.notFound:
        notFound.add(manual);
      default:
        untouched.add(manual);
    }
  }

  final unmatched = imported
      .where((i) => !pairedImported.contains(i.id))
      .toList();
  return ReconciliationResult(
    pairs: pairs,
    notFound: notFound,
    stillAwaiting: stillAwaiting,
    untouched: untouched,
    notLaunched: unmatched
        .where(
          (i) => isTrackedSpending(
            i.type,
            i.categoryId,
            trackedCategoryIds,
            ownTransfer: i.ownTransfer,
          ),
        )
        .toList(),
    unmatchedImported: unmatched,
  );
}

bool isTrackedSpending(
  TransactionType type,
  String? categoryId,
  Set<String> trackedCategoryIds, {
  required bool ownTransfer,
}) =>
    !ownTransfer &&
    (type == TransactionType.purchase || type == TransactionType.transferOut) &&
    categoryId != null &&
    trackedCategoryIds.contains(categoryId);

class _Edge {
  _Edge(this.pair, this.importedIndex);

  final ReconciliationPair pair;
  final int importedIndex;
}

int _byPreference(_Edge a, _Edge b) {
  final pa = a.pair;
  final pb = b.pair;
  final byDays = pa.dayDifference.compareTo(pb.dayDifference);
  if (byDays != 0) return byDays;
  final byAmount = pa.spendDifferenceCents.abs().compareTo(
    pb.spendDifferenceCents.abs(),
  );
  if (byAmount != 0) return byAmount;
  final byAge = pa.manual.createdAt.compareTo(pb.manual.createdAt);
  if (byAge != 0) return byAge;
  final byManualId = pa.manual.id.compareTo(pb.manual.id);
  if (byManualId != 0) return byManualId;
  return a.importedIndex.compareTo(b.importedIndex);
}

_Edge? _evaluate(ManualEntry manual, ImportedEntry imported, int index) {
  final pair = evaluatePair(manual, imported);
  return pair == null ? null : _Edge(pair, index);
}

/// R11.2/R11.3/R11.5: o par que `manual` e `imported` formariam, ou nulo se
/// não podem formar par. Também reconstrói um par já gravado (diferenças e
/// aviso de parcelamento) sem rodar a conciliação inteira de novo.
ReconciliationPair? evaluatePair(ManualEntry manual, ImportedEntry imported) {
  if (!_mayPair(manual, imported)) return null;

  final comparison = _compare(manual, imported);
  if (comparison == null) return null;
  final (manualValue, importedValue, warning) = comparison;

  final days = _dayDifference(manual, imported);
  if (days > maxSuggestedDayDifference) return null;

  final difference = importedValue.abs() - manualValue.abs();
  if (!_withinAmountTolerance(difference, manualValue)) return null;

  final exact = days == 0 && difference == 0 && warning == null;
  return ReconciliationPair(
    manual: manual,
    imported: imported,
    kind: exact ? PairKind.automatic : PairKind.suggested,
    dayDifference: days,
    spendDifferenceCents: difference,
    warning: warning,
  );
}

ReconciliationPair? linkPair(ManualEntry manual, ImportedEntry imported) {
  if (!_mayPair(manual, imported)) return null;

  final comparison = _compare(manual, imported);
  if (comparison == null) return null;
  final (manualValue, importedValue, warning) = comparison;

  return ReconciliationPair(
    manual: manual,
    imported: imported,
    kind: PairKind.linked,
    dayDifference: _dayDifference(manual, imported),
    spendDifferenceCents: importedValue.abs() - manualValue.abs(),
    warning: warning,
  );
}

List<ReconciliationPair> linkCandidates(
  ManualEntry manual,
  Iterable<ImportedEntry> imported,
) {
  final edges = <_Edge>[];
  var index = 0;
  for (final entry in imported) {
    final pair = linkPair(manual, entry);
    if (pair != null) edges.add(_Edge(pair, index));
    index++;
  }
  edges.sort(_byProximity);
  return [for (final edge in edges) edge.pair];
}

int _byProximity(_Edge a, _Edge b) {
  final byDays = a.pair.dayDifference.compareTo(b.pair.dayDifference);
  if (byDays != 0) return byDays;
  final byAmount = a.pair.spendDifferenceCents.abs().compareTo(
    b.pair.spendDifferenceCents.abs(),
  );
  if (byAmount != 0) return byAmount;
  return a.importedIndex.compareTo(b.importedIndex);
}

bool _mayPair(ManualEntry manual, ImportedEntry imported) =>
    manual.accountId == imported.accountId &&
    imported.type != TransactionType.billPayment &&
    manual.amountCents.sign == imported.amountCents.sign;

/// R11.5: valores comparáveis do par (parcela com parcela, total com total) e
/// o aviso quando os modos de parcelamento diferem. Nulo = não podem formar par.
(int, int, PairWarning?)? _compare(ManualEntry m, ImportedEntry i) {
  final mi = m.installment;
  final ii = i.installment;
  if (mi == null && ii == null) return (m.amountCents, i.amountCents, null);
  if (mi != null && ii != null) {
    if (mi != ii) return null;
    return (m.amountCents, i.amountCents, null);
  }
  if (mi == null) {
    // À vista no app, parcelado no banco: só a 1ª parcela representa a compra.
    if (!ii!.isFirst) return null;
    return (
      m.amountCents,
      i.amountCents * ii.total,
      PairWarning.launchedLumpSumCameInInstallments,
    );
  }
  if (!mi.isFirst) return null;
  return (
    m.amountCents * mi.total,
    i.amountCents,
    PairWarning.launchedInInstallmentsCameLumpSum,
  );
}

/// Menor diferença entre a data do importado e a data da compra ou a data
/// esperada da parcela (o banco pode trazer qualquer uma das duas — §11).
int _dayDifference(ManualEntry manual, ImportedEntry imported) {
  final byPurchase = manual.date.daysApart(imported.date);
  final byExpected = manual.expectedDate.daysApart(imported.date);
  return byPurchase < byExpected ? byPurchase : byExpected;
}

bool _withinAmountTolerance(int difference, int manualValue) {
  final diff = difference.abs();
  return diff <= minAmountToleranceCents ||
      diff * 100 <= manualValue.abs() * amountTolerancePercent;
}

/// Atalho para o texto "Lançado à vista, veio parcelado em 10x".
int? installmentsInWarning(ReconciliationPair pair) => switch (pair.warning) {
  PairWarning.launchedLumpSumCameInInstallments =>
    pair.imported.installment?.total,
  PairWarning.launchedInInstallmentsCameLumpSum =>
    pair.manual.installment?.total,
  null => null,
};

/// Parcelas manuais irmãs que deixam de fazer sentido quando o manual
/// parcelado é unido a uma compra que veio à vista: o grupo do importado
/// prevalece (R11.5), então as demais parcelas do grupo devem ser excluídas.
String? supersededInstallmentGroup(ReconciliationPair pair) =>
    pair.warning == PairWarning.launchedInInstallmentsCameLumpSum
    ? pair.manual.installmentGroupId
    : null;
