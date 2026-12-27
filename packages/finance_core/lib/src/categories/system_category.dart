import '../transactions/transaction_enums.dart';

/// Natureza da categoria (§4 Category.natureza).
enum CategoryNature { expense, income }

CategoryNature categoryNatureOf({
  required int amountCents,
  required TransactionType type,
}) => amountCents > 0 && type != TransactionType.refund
    ? CategoryNature.income
    : CategoryNature.expense;

/// Categorias iniciais da §6. Não podem ser excluídas, só renomeadas,
/// recoloridas, arquivadas ou ter o acompanhamento alterado.
///
/// O nome do valor é a chave estável gravada no banco (`systemKey`); [label] é
/// só o nome inicial, que o usuário pode trocar.
enum SystemCategory {
  restaurants('Restaurantes e Delivery', trackedByDefault: true),
  leisure('Lazer', trackedByDefault: true),
  shopping('Compras', trackedByDefault: true),
  groceries('Mercado'),
  transport('Transporte'),
  housing('Moradia'),
  bills('Contas e Serviços'),
  subscriptions('Assinaturas'),
  health('Saúde'),
  education('Educação'),
  personalCare('Cuidados Pessoais'),
  travel('Viagem'),
  pets('Pets'),
  giftsAndDonations('Presentes e Doações'),
  feesAndInterest('Tarifas e Juros', canBeTracked: false, automatic: true),
  transfers('Transferências', automatic: true),
  undetailedBill('Fatura não detalhada', canBeTracked: false, automatic: true),
  investment('Investimento', canBeTracked: false, automatic: true),
  other('Outros', automatic: true),
  salary('Salário', nature: CategoryNature.income),
  freelance('Freelance', nature: CategoryNature.income),
  investmentIncome('Rendimentos', nature: CategoryNature.income),
  reimbursements('Reembolsos', nature: CategoryNature.income),
  otherIncome(
    'Outras Entradas',
    nature: CategoryNature.income,
    automatic: true,
  ),
  investmentWithdrawal(
    'Resgate de investimento',
    nature: CategoryNature.income,
    automatic: true,
  );

  const SystemCategory(
    this.label, {
    this.nature = CategoryNature.expense,
    this.trackedByDefault = false,
    bool canBeTracked = true,
    bool automatic = false,
  }) : _canBeTracked = canBeTracked,
       _automatic = automatic;

  final String label;
  final CategoryNature nature;

  /// R3.2: acompanhadas por padrão.
  final bool trackedByDefault;
  final bool _canBeTracked;
  final bool _automatic;

  /// R3.6 e §6: entradas, "Tarifas e Juros" e "Fatura não detalhada" nunca são
  /// acompanhadas.
  bool get canBeTracked => nature == CategoryNature.expense && _canBeTracked;

  /// T09: o app põe lançamentos nestas sozinho (§5.2, R2.1, R7.4); arquivar
  /// deixaria importados numa categoria escondida. As demais podem ser
  /// arquivadas (§6).
  bool get canBeArchived => !_automatic;

  bool get isInvestment => this == investment || this == investmentWithdrawal;
}
