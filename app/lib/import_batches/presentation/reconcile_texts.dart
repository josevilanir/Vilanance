import 'package:finance_core/finance_core.dart';

import '../../l10n/dates.dart';

/// R11.5: "Lançado à vista, veio parcelado em 10x".
String? pairWarningText(ReconciliationPair pair) {
  final n = installmentsInWarning(pair);
  return switch (pair.warning) {
    PairWarning.launchedLumpSumCameInInstallments =>
      'Lançado à vista, veio parcelado em ${n}x',
    PairWarning.launchedInInstallmentsCameLumpSum =>
      'Lançado parcelado em ${n}x, veio à vista',
    null => null,
  };
}

/// R11.3: "+ R$ 8,00" quando o banco cobrou mais; "− R$ 2,50" quando menos.
String differenceText(int spendDifferenceCents) => spendDifferenceCents == 0
    ? 'mesmo valor'
    : '${spendDifferenceCents > 0 ? '+' : '−'} '
          '${formatBrl(spendDifferenceCents.abs())}';

/// R11.9: "Você não tinha lançado estes 3 gastos de Restaurantes e Delivery".
String notLaunchedText(int count, String category) => count == 1
    ? 'Você não tinha lançado este gasto de $category'
    : 'Você não tinha lançado estes $count gastos de $category';

/// R11.8: "5 lançamentos depois de 25/10 aguardam a próxima fatura".
String awaitingNextText(int count, DateTime periodEnd, {required bool card}) {
  final document = card ? 'a próxima fatura' : 'o próximo extrato';
  final after = dayMonth(periodEnd);
  return count == 1
      ? '1 lançamento depois de $after aguarda $document'
      : '$count lançamentos depois de $after aguardam $document';
}
