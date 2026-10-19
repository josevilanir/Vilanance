/// Tipo da conta (§4 Account.tipo).
enum AccountKind {
  creditCard,
  checking,

  /// Carteira: dinheiro em espécie. Nunca recebe arquivo, nunca concilia (R11.12).
  wallet;

  bool get isImportable => this != AccountKind.wallet;
}

/// Instituição da conta (§4 Account.instituição).
enum Institution { nubank, bancoDoBrasil, other, none }
