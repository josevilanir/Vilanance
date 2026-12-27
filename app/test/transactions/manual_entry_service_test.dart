import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/merchant_rules/data/merchant_rules_repository.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';

import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 19, 12);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late ManualEntryService service;
  late String card;
  late String wallet;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    service = container.read(manualEntryServiceProvider);
    final accounts = AccountsRepository(db);
    card = await accounts.create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    wallet = (await accounts.wallet()).id;
    cat = await CategoriesRepository(db).systemIds();
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  ManualEntryDraft draft({
    int cents = 3700,
    SystemCategory? category = SystemCategory.leisure,
    String? account,
    DateTime? date,
    String? description,
    int installments = 1,
    bool income = false,
  }) => ManualEntryDraft(
    amountCents: cents,
    categoryId: category == null ? null : cat[category],
    accountId: account ?? card,
    date: date ?? DateTime(2026, 10, 19),
    description: description,
    installments: installments,
    income: income,
  );

  Future<List<TransactionRow>> rows() => db.select(db.transactions).get();

  test('R9.5 falha depois de inserir não deixa o lançamento gravado', () async {
    await db.customStatement(
      'CREATE TRIGGER falha BEFORE UPDATE ON ${db.appSettings.actualTableName} '
      "BEGIN SELECT RAISE(ABORT, 'falha'); END",
    );

    await expectLater(service.save(draft(installments: 3)), throwsA(anything));

    expect(await rows(), isEmpty);
    expect(await db.select(db.installmentGroups).get(), isEmpty);
  });

  group('R9.2 validação', () {
    test('valor, categoria e data futura são recusados sem gravar', () async {
      final result = await service.save(
        draft(cents: 0, category: null, date: DateTime(2026, 10, 20)),
      );
      expect(
        (result as ManualEntryRejected).errors,
        containsAll(ManualEntryError.values),
      );
      expect(await rows(), isEmpty);
    });
  });

  group('R9.3–R9.5 gravação', () {
    test(
      'gasto vira saída confirmada, descrição = categoria, conta lembrada',
      () async {
        final result = await service.save(draft()) as ManualEntrySaved;

        final row = (await rows()).single;
        expect(result.ids, {row.id});
        expect(row.amountCents, -3700);
        expect(row.type, TransactionType.purchase);
        expect(row.origin, TransactionOrigin.manual);
        expect(row.recordStatus, RecordStatus.confirmed);
        expect(row.cleanDescription, 'Lazer');
        expect(row.competence, YearMonth(2026, 10));
        expect(row.purchaseDate, DateTime.utc(2026, 10, 19));
        expect((await SettingsRepository(db).get()).lastManualAccountId, card);
      },
    );

    test('R9.4 cartão fica aguardando fatura; Carteira não concilia', () async {
      await service.save(draft(description: 'Cinema'));
      await service.save(draft(account: wallet, description: 'Pipoca'));
      final byName = {for (final r in await rows()) r.cleanDescription: r};
      expect(
        byName['Cinema']!.reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
      expect(byName['Pipoca']!.reconciliationStatus, ReconciliationStatus.none);
    });

    test('entrada é positiva', () async {
      await service.save(draft(income: true, category: SystemCategory.salary));
      final row = (await rows()).single;
      expect(row.amountCents, 3700);
      expect(row.type, TransactionType.income);
    });
  });

  test('R9.7 / R1.3 parcelado em 10x gera 10 linhas, uma por mês', () async {
    final result =
        await service.save(draft(cents: 120000, installments: 10))
            as ManualEntrySaved;

    final all = await rows()
      ..sort((a, b) => a.installmentNumber!.compareTo(b.installmentNumber!));
    expect(result.ids, hasLength(10));
    expect(all.map((r) => r.amountCents).toSet(), {-12000});
    expect(all.first.competence, YearMonth(2026, 10));
    expect(all.last.competence, YearMonth(2027, 7));
    expect(
      all.every((r) => r.reconciliationStatus == ReconciliationStatus.awaiting),
      isTrue,
    );
    expect(await db.select(db.installmentGroups).get(), hasLength(1));
  });

  test('Desfazer apaga as linhas e o grupo de parcelas', () async {
    final saved =
        await service.save(draft(cents: 30000, installments: 3))
            as ManualEntrySaved;
    await service.undo(saved.ids);
    expect(await rows(), isEmpty);
    expect(await db.select(db.installmentGroups).get(), isEmpty);
  });

  test('R9.3 lembra a última conta, salvo quando o rascunho pede', () async {
    await service.save(
      ManualEntryDraft(
        amountCents: 100,
        categoryId: cat[SystemCategory.leisure],
        accountId: card,
        date: today,
        rememberAccount: false,
      ),
    );
    expect((await SettingsRepository(db).get()).lastManualAccountId, isNull);
    await service.save(draft());
    expect((await SettingsRepository(db).get()).lastManualAccountId, card);
  });

  test('R9.8 descrição com regra sugere a categoria', () async {
    expect(
      await service.suggestCategory('Uber'),
      cat[SystemCategory.transport],
    );
    expect(await service.suggestCategory('padaria do zé'), isNull);
  });

  test('R7.6 sugestão só vale categoria de gasto e ativa', () async {
    final rules = MerchantRulesRepository(db);
    Future<void> learn(String pattern, SystemCategory category) => rules.insert(
      RuleProposal(
        pattern: pattern,
        matchType: RuleMatchType.contains,
        cleanName: pattern,
        categoryId: cat[category],
        origin: RuleOrigin.learned,
      ),
      now: today,
    );
    await learn('EMPRESA X', SystemCategory.salary);
    await learn('CINE Y', SystemCategory.leisure);

    expect(await service.suggestCategory('Empresa X'), isNull);
    expect(
      await service.suggestCategory('Cine Y'),
      cat[SystemCategory.leisure],
    );

    await (db.update(db.categories)
          ..where((c) => c.id.equals(cat[SystemCategory.leisure]!)))
        .write(const CategoriesCompanion(archived: Value(true)));
    expect(await service.suggestCategory('Cine Y'), isNull);
  });

  test('R9.9 sugere descrições já usadas pelo começo', () async {
    await service.save(draft(description: 'Cinemark'));
    await service.save(draft(description: 'Cinépolis'));
    await service.save(draft(description: 'Padaria'));
    expect(
      await service.descriptionSuggestions('cin'),
      unorderedEquals(['Cinemark', 'Cinépolis']),
    );
    expect(await service.descriptionSuggestions('100%'), isEmpty);
  });

  test('R10.9 prévia: Lazer R\$ 280 → R\$ 317 de R\$ 450 (70%)', () async {
    await BudgetsRepository(db).insert(
      Budget(
        id: 'teto',
        categoryId: cat[SystemCategory.leisure]!,
        kind: BudgetKind.fixedAmount,
        amountCents: 45000,
        validFrom: YearMonth(2026, 1),
      ),
    );
    await service.save(draft(cents: 28000));

    final preview = await service.preview(
      categoryId: cat[SystemCategory.leisure]!,
      date: DateTime(2026, 10, 19),
      amountCents: 3700,
    );
    expect(preview!.before.spentCents, 28000);
    expect(preview.after.spentCents, 31700);
    expect(preview.after.limitCents, 45000);
    expect(preview.after.percentUsed, 70);
    expect(
      await service.preview(
        categoryId: cat[SystemCategory.shopping]!,
        date: DateTime(2026, 10, 19),
        amountCents: 100,
      ),
      isNull,
    );
  });

  test('R9.11 mês completo grava com aviso', () async {
    final september = draft(date: DateTime(2026, 9, 10));
    final partial = await service.save(september) as ManualEntrySaved;
    expect(partial.inCompleteMonth, isFalse, reason: 'cartão sem fatura');

    // Lote do cartão confirmado até 30/09: setembro fica completo (R12.2).
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'lote',
            accountId: Value(card),
            fileName: 'fatura.csv',
            fileHash: 'h',
            format: 'nubankCardCsv',
            status: BatchStatus.confirmed,
            periodStart: Value(DateTime.utc(2026, 9, 1)),
            periodEnd: Value(DateTime.utc(2026, 9, 30)),
            createdAt: today,
          ),
        );
    final complete = await service.save(september) as ManualEntrySaved;
    expect(complete.inCompleteMonth, isTrue);

    final current = await service.save(draft()) as ManualEntrySaved;
    expect(current.inCompleteMonth, isFalse, reason: 'R12.4 mês corrente');
  });
}
