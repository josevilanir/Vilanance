import 'dart:convert';

import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/import_batches/application/batch_confirmation_service.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/merchant_rules/data/merchant_rules_repository.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/fake_statement_files.dart';
import '../support/test_database.dart';

StatementFile accountCsv(List<(String, String)> lines) {
  final rows = [
    for (final (i, (amount, description)) in lines.indexed)
      '05/10/2026,$amount,id-$i,$description',
  ];
  return StatementFile(
    'conta.csv',
    utf8.encode('Data,Valor,Identificador,Descrição\n${rows.join('\n')}\n'),
  );
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late Map<SystemCategory, String> categories;

  Future<String> createAccount(String name, AccountKind kind) =>
      AccountsRepository(db).create(
        name: name,
        institution: Institution.nubank,
        kind: kind,
        now: DateTime.utc(2026),
      );

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 30, 12)),
      ],
    );
    categories = await CategoriesRepository(db).systemIds();
    await createAccount('Nubank Conta', AccountKind.checking);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<String> receive(StatementFile file) async =>
      (await container.read(receiveServiceProvider).start(file)
              as ReceiveStarted)
          .batchId;

  Future<Map<String, String?>> categoriesOf(String batchId) async => {
    for (final r in await TransactionsRepository(db).byBatch(batchId))
      r.originalDescription!: r.categoryId,
  };

  Future<void> rule(
    String pattern,
    String categoryId, {
    RuleOrigin origin = RuleOrigin.user,
  }) => MerchantRulesRepository(db).insert(
    RuleProposal(
      pattern: pattern,
      matchType: RuleMatchType.exact,
      origin: origin,
      categoryId: categoryId,
    ),
  );

  test('R15.5 aplicação vira Investimento e resgate, Resgate', () async {
    final batchId = await receive(
      accountCsv([('-500.00', 'Aplicação RDB'), ('200.00', 'Resgate RDB')]),
    );

    expect(await categoriesOf(batchId), {
      'Aplicação RDB': investmentCategoryId,
      'Resgate RDB': investmentWithdrawalCategoryId,
    });
  });

  test('R15.5 Pix a pessoa e rendimento da conta ficam como antes', () async {
    const pix = 'Transferência enviada pelo Pix - CAIXINHA DO NUBANK';
    final batchId = await receive(
      accountCsv([('-50.00', pix), ('0.37', 'Rendimento da conta')]),
    );

    expect(await categoriesOf(batchId), {
      pix: categories[SystemCategory.transfers],
      'Rendimento da conta': null,
    });
  });

  test('R15.5 compra no cartão não vira investimento', () async {
    await createAccount('Nubank Cartão', AccountKind.creditCard);

    final batchId = await receive(cardCsv(['2026-10-04,Aplicacao RDB,500.00']));

    expect(
      (await categoriesOf(batchId))['Aplicacao RDB'],
      isNot(investmentCategoryId),
    );
  });

  test('R15.5 investimento vence a regra de sistema', () async {
    final batchId = await receive(
      accountCsv([('-500.00', 'Aplicação RDB IFOOD')]),
    );

    expect((await categoriesOf(batchId)).values.single, investmentCategoryId);
  });

  test('R7.3 regra da pessoa vence o reconhecimento', () async {
    final leisure = categories[SystemCategory.leisure]!;
    await rule('Aplicação RDB', leisure);

    final batchId = await receive(accountCsv([('-500.00', 'Aplicação RDB')]));

    expect((await categoriesOf(batchId)).values.single, leisure);
  });

  test('R7.6 regra aprendida de aporte não põe gasto num resgate', () async {
    await rule('Nu Reserva', investmentCategoryId, origin: RuleOrigin.learned);

    final batchId = await receive(accountCsv([('300.00', 'Nu Reserva')]));

    expect(
      (await categoriesOf(batchId)).values.single,
      investmentWithdrawalCategoryId,
    );
  });

  test('R7.6 regra da pessoa de resgate não põe entrada num aporte', () async {
    await rule('Cofrinho', investmentWithdrawalCategoryId);

    final batchId = await receive(accountCsv([('-300.00', 'Cofrinho')]));

    expect((await categoriesOf(batchId)).values.single, investmentCategoryId);
  });

  test('R15.2 aporte e resgate ficam fora do gasto e das entradas', () async {
    final batchId = await receive(
      accountCsv([
        ('4500.00', 'Salário'),
        ('-45.00', 'Compra no débito - BARBEARIA SEU ZE'),
        ('-500.00', 'Aplicação RDB'),
        ('200.00', 'Resgate RDB'),
      ]),
    );
    await container
        .read(batchReconciliationServiceProvider)
        .ensureReconciled(batchId);
    final confirmation = container.read(batchConfirmationServiceProvider);

    expect((await confirmation.summary(batchId)).fileSpentCents, 4500);

    await confirmation.confirm(batchId);
    final month = YearMonth(2026, 10);
    final totals = summarizeMonth(
      month,
      await TransactionsRepository(db).ledgerFor(month),
    );

    expect(totals.spentCents, 4500);
    expect(totals.incomeCents, 450000);
    expect(totals.netInvestedCents, 30000);
  });
}
