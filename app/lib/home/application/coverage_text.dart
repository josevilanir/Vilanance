import 'package:finance_core/finance_core.dart';

import '../../database/app_database.dart';
import '../../l10n/dates.dart';

/// R12.3: o que falta para o mês fechar, por conta.
/// "Falta a fatura do Nubank Cartão de 26/10 a 31/10".
String missingCoverageText(MissingCoverage missing, AccountRow? account) {
  final document = account?.kind == AccountKind.creditCard
      ? 'a fatura'
      : 'o extrato';
  final name = account?.name ?? 'uma conta';
  final from = dayMonth(missing.from);
  final to = dayMonth(missing.to);
  final period = from == to ? 'do dia $from' : 'de $from a $to';
  return 'Falta $document do $name $period';
}

/// Nome da etapa do wizard (T05) para a faixa "Continuar recebimento".
String wizardStepName(int step) => switch (step) {
  1 => 'Receber',
  2 => 'Leitura',
  3 => 'Conciliar',
  4 => 'Revisar',
  _ => 'Confirmar',
};
