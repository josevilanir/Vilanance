/// Natureza da categoria (§4 Category.natureza).
enum CategoryNature { expense, income }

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
  feesAndInterest('Tarifas e Juros', canBeTracked: false),
  transfers('Transferências'),
  undetailedBill('Fatura não detalhada', canBeTracked: false),
  other('Outros'),
  salary('Salário', nature: CategoryNature.income),
  freelance('Freelance', nature: CategoryNature.income),
  investmentIncome('Rendimentos', nature: CategoryNature.income),
  reimbursements('Reembolsos', nature: CategoryNature.income),
  otherIncome('Outras Entradas', nature: CategoryNature.income);

  const SystemCategory(
    this.label, {
    this.nature = CategoryNature.expense,
    this.trackedByDefault = false,
    bool canBeTracked = true,
  }) : _canBeTracked = canBeTracked;

  final String label;
  final CategoryNature nature;

  /// R3.2: acompanhadas por padrão.
  final bool trackedByDefault;
  final bool _canBeTracked;

  /// R3.6 e §6: entradas, "Tarifas e Juros" e "Fatura não detalhada" nunca são
  /// acompanhadas.
  bool get canBeTracked => nature == CategoryNature.expense && _canBeTracked;
}
