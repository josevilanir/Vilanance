import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:statement_parser/statement_parser.dart';

import 'converters.dart';

// Modelo de dados da §4 da spec. Dinheiro em centavos com sinal; enums
// gravados pelo nome (`textEnum`); datas de calendário em UTC.

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get institution => textEnum<Institution>()();
  TextColumn get kind => textEnum<AccountKind>()();
  IntColumn get closingDay => integer().nullable()();
  IntColumn get dueDay => integer().nullable()();

  /// `ACCTID` do OFX, para reconhecer a conta no recebimento (R4.2).
  TextColumn get fileAccountId => text().nullable()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Nome do ícone Material (`restaurant`, `local_activity`…).
  TextColumn get icon => text()();

  /// Matiz OKLCH da cor da categoria (protótipo); nula = cinza neutro.
  IntColumn get colorHue => integer().nullable()();
  TextColumn get nature => textEnum<CategoryNature>()();

  /// R3.1: aparece no "+ Lançar" e pode ter teto.
  BoolColumn get tracked => boolean().withDefault(const Constant(false))();

  /// Chave da §6 para categorias de sistema; nula nas do usuário.
  TextColumn get systemKey => textEnum<SystemCategory>().nullable().unique()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('StatementRow')
class Statements extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  IntColumn get referenceMonth => integer().map(const YearMonthConverter())();
  DateTimeColumn get closingDate => dateTime().nullable()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  IntColumn get printedTotalCents => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Status do lote (§4 ImportBatch.status).
enum BatchStatus { staging, confirmed, discarded, undone }

@DataClassName('ImportBatchRow')
class ImportBatches extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().nullable().references(Accounts, #id)();
  TextColumn get statementId => text().nullable().references(Statements, #id)();
  TextColumn get fileName => text()();

  /// R5.1: arquivo repetido. Não é único: um lote desfeito pode voltar.
  TextColumn get fileHash => text()();
  TextColumn get format => text()();
  TextColumn get status => textEnum<BatchStatus>()();
  DateTimeColumn get periodStart => dateTime().nullable()();
  DateTimeColumn get periodEnd => dateTime().nullable()();
  IntColumn get readCount => integer().withDefault(const Constant(0))();
  IntColumn get ignoredCount => integer().withDefault(const Constant(0))();

  /// R4.5: linhas ignoradas com motivo, em JSON.
  TextColumn get ignoredLines => text().withDefault(const Constant('[]'))();

  /// Legado do wizard de 5 etapas: o recebimento agora é uma tela só e a
  /// coluna não é mais lida nem gravada. Fica para não exigir migration.
  IntColumn get wizardStep => integer().withDefault(const Constant(1))();

  /// R11.1: quando a conciliação rodou para este lote. Ela roda uma vez só ao
  /// abrir o resultado do recebimento: sair e voltar não desfaz as escolhas.
  DateTimeColumn get reconciledAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get confirmedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('InstallmentGroupRow')
class InstallmentGroups extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get cleanDescription => text()();
  IntColumn get totalInstallments => integer()();
  IntColumn get installmentAmountCents => integer()();
  DateTimeColumn get purchaseDate => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TransactionRow')
@TableIndex(name: 'tx_account_date', columns: {#accountId, #purchaseDate})
@TableIndex(name: 'tx_competence', columns: {#competence})
@TableIndex(name: 'tx_reconciliation', columns: {#reconciliationStatus})
@TableIndex(name: 'tx_batch', columns: {#batchId})
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get statementId => text().nullable().references(Statements, #id)();

  /// Nulo = manual lançado fora do recebimento.
  TextColumn get batchId => text().nullable().references(ImportBatches, #id)();
  TextColumn get origin => textEnum<TransactionOrigin>()();
  DateTimeColumn get purchaseDate => dateTime()();

  /// R1: mês de competência, calculado ao gravar.
  IntColumn get competence => integer().map(const YearMonthConverter())();

  /// R6.1: texto como veio do banco; nulo no manual.
  TextColumn get originalDescription => text().nullable()();
  TextColumn get cleanDescription => text()();
  IntColumn get amountCents => integer()();
  TextColumn get type => textEnum<TransactionType>()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();

  /// R2.2.
  BoolColumn get ownTransfer => boolean().withDefault(const Constant(false))();
  TextColumn get installmentGroupId =>
      text().nullable().references(InstallmentGroups, #id)();
  IntColumn get installmentNumber => integer().nullable()();
  IntColumn get installmentTotal => integer().nullable()();
  TextColumn get originalCurrency => text().nullable()();
  IntColumn get originalAmountCents => integer().nullable()();
  TextColumn get recordStatus => textEnum<RecordStatus>()();

  /// Revisão do lote (marcar ou desmarcar o importado).
  BoolColumn get includedInBatch =>
      boolean().withDefault(const Constant(true))();
  TextColumn get duplicateFlag =>
      textEnum<DedupFlag>().withDefault(Constant(DedupFlag.none.name))();
  TextColumn get duplicateOfId => text().nullable()();

  /// Só manuais (R9.4, R11).
  TextColumn get reconciliationStatus =>
      textEnum<ReconciliationStatus>().nullable()();

  /// No manual conciliado: o importado que o substituiu. No importado: o
  /// manual que ele absorveu.
  TextColumn get reconciledWithId => text().nullable()();
  TextColumn get pairKind => textEnum<PairKind>().nullable()();

  /// Só no importado em staging: o usuário separou o par no resultado do
  /// recebimento. O vínculo fica para o alternador "Unir" e é desfeito ao
  /// confirmar o lote.
  BoolColumn get pairDeclined => boolean().withDefault(const Constant(false))();

  /// R5.2.
  TextColumn get dedupHash => text().nullable()();
  TextColumn get note => text().nullable()();

  /// R19.1: soma das partes de outras pessoas, com o sinal do lançamento.
  /// Quem calcula é o `PeopleRepository`, junto com as partes.
  IntColumn get othersCents => integer().withDefault(const Constant(0))();

  /// R19.5: a marcação de "só esta" não passa para as parcelas seguintes.
  BoolColumn get sharesOneOff => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// R19: quem divide compras com a pessoa. Nunca é apagada (R19.11).
@DataClassName('PersonRow')
class People extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// R19.1: a parte de uma pessoa num lançamento, com o sinal dele.
@DataClassName('TransactionShareRow')
@TableIndex(name: 'share_person', columns: {#personId})
class TransactionShares extends Table {
  TextColumn get transactionId =>
      text().references(Transactions, #id, onDelete: KeyAction.cascade)();
  TextColumn get personId => text().references(People, #id)();
  IntColumn get amountCents => integer()();

  @override
  Set<Column> get primaryKey => {transactionId, personId};
}

@DataClassName('MerchantRuleRow')
class MerchantRules extends Table {
  TextColumn get id => text()();
  TextColumn get pattern => text()();
  TextColumn get matchType => textEnum<RuleMatchType>()();
  TextColumn get cleanName => text().nullable()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();

  /// Só `user` e `learned` são gravadas; as de sistema vêm do código.
  TextColumn get origin => textEnum<RuleOrigin>()();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('BudgetRow')
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get kind => textEnum<BudgetKind>()();
  IntColumn get basisPoints => integer().nullable()();
  IntColumn get amountCents => integer().nullable()();
  IntColumn get validFrom => integer().map(const YearMonthConverter())();
  IntColumn get validUntil =>
      integer().map(const YearMonthConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Configurações (§4 Settings). Linha única, id = 1.
///
/// `INTEGER PRIMARY KEY` é apelido do `rowid` no SQLite e ignora o `DEFAULT`:
/// o `CHECK` é o que garante a linha única.
@DataClassName('SettingsRow')
class AppSettings extends Table {
  // A DSL do Drift referencia a própria coluna no CHECK; não há recursão.
  // ignore: recursive_getters
  IntColumn get id => integer().check(id.equals(1))();
  BoolColumn get biometricsEnabled =>
      boolean().withDefault(const Constant(false))();

  /// R13.2: rebloqueio após 30 s em segundo plano.
  IntColumn get lockAfterSeconds => integer().withDefault(const Constant(30))();

  /// R13.5.
  BoolColumn get discreetMode => boolean().withDefault(const Constant(false))();
  BoolColumn get onboardingDone =>
      boolean().withDefault(const Constant(false))();

  /// R10.3: base para tetos em %.
  IntColumn get referenceIncomeCents => integer().nullable()();

  IntColumn get investmentGoalCents => integer().nullable()();

  /// R9.3: última conta usada no "+ Lançar".
  TextColumn get lastManualAccountId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

enum SuggestionStatus { pending, accepted, discarded, unread }

@DataClassName('SuggestionRow')
@TableIndex(name: 'suggestion_fingerprint', columns: {#fingerprint})
class NotificationSuggestions extends Table {
  TextColumn get id => text()();
  TextColumn get noticeKey => text().unique()();
  TextColumn get package => text()();
  TextColumn get fingerprint => text()();
  DateTimeColumn get postedAt => dateTime()();
  TextColumn get status => textEnum<SuggestionStatus>()();
  IntColumn get amountCents => integer().nullable()();
  TextColumn get merchant => text().nullable()();
  TextColumn get kind => textEnum<BankNoticeKind>().nullable()();
  IntColumn get installments => integer().withDefault(const Constant(1))();
  TextColumn get chosenAccountId =>
      text().nullable().references(Accounts, #id)();
  TextColumn get chosenCategoryId =>
      text().nullable().references(Categories, #id)();
  TextColumn get rawText => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
