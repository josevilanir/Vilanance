import 'package:finance_core/finance_core.dart';

String accountKindLabel(AccountKind kind) => switch (kind) {
  AccountKind.creditCard => 'Cartão de crédito',
  AccountKind.checking => 'Conta corrente',
  AccountKind.wallet => 'Carteira',
};

String institutionLabel(Institution institution) => switch (institution) {
  Institution.nubank => 'Nubank',
  Institution.bancoDoBrasil => 'Banco do Brasil',
  Institution.other => 'Outro banco',
  Institution.none => 'Nenhum',
};
