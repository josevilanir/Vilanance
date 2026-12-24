import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/import_batches/application/batch_confirmation_service.dart';
import 'package:vilanance/import_batches/application/batch_history_service.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';
import 'package:vilanance/transactions/data/transactions_repository.dart';

import '../support/fake_statement_files.dart';
import '../support/test_database.dart';

final today = DateTime.utc(2026, 10, 30, 12);
final october = YearMonth(2026, 10);

/// F01/F02/F03/F05: fatura de 26/09 a 20/10.
final octoberFile = cardCsv([
  '2026-09-26,Ifd*Ifood,45.90',
  '2026-10-04,Cinemark Iguatemi,37.50',
  '2026-10-12,PAG*BARDOZE,88.00',
  '2026-10-20,Uber *Trip,25.00',
]);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late ReceiveService receive;
  late BatchReconciliationService reconciliation;
  late BatchConfirmationService confirmation;
  late BatchHistoryService history;
  late TransactionsRepository transactions;
  late Map<SystemCategory, String> categories;
  late String card;

  setUp(() async {
    db = openTestDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => today),
      ],
    );
    receive = container.read(receiveServiceProvider);
    reconciliation = container.read(batchReconciliationServiceProvider);
    confirmation = container.read(batchConfirmationServiceProvider);
    history = container.read(batchHistoryServiceProvider);
    transactions = TransactionsRepository(db);
    categories = await CategoriesRepository(db).systemIds();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      now: DateTime.utc(2026, 1, 1),
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<String> launch(
    int cents,
    DateTime date, {
    SystemCategory category = SystemCategory.leisure,
    String? description,
    String? account,
    int installments = 1,
    String? batchId,
  }) async {
    final saved =
        await container
                .read(manualEntryServiceProvider)
                .save(
                  ManualEntryDraft(
                    amountCents: cents,
                    categoryId: categories[category],
                    accountId: account ?? card,
                    date: date,
                    description: description,
                    installments: installments,
                    batchId: batchId,
                  ),
                )
            as ManualEntrySaved;
    return saved.ids.first;
  }

  Future<String> started(StatementFile file) async =>
      (await receive.start(file) as ReceiveStarted).batchId;

  Future<int> octoberSpent() async =>
      summarizeMonth(october, await transactions.ledgerFor(october)).spentCents;

  Future<TransactionRow> row(String id) async => (await transactions.byId(id))!;

  Future<List<TransactionRow>> batchRows(String batchId) =>
      transactions.byBatch(batchId);

  group('Etapa 1 (R4.1, R4.2, R4.7, R5.1)', () {
    test('R4.1 cria o lote em staging, com a leitura (R4.5)', () async {
      final batchId = await started(octoberFile);
      final batch = (await db.select(db.importBatches).getSingle());
      expect(batch.id, batchId);
      expect(batch.status, BatchStatus.staging);
      expect(batch.accountId, card);
      expect(batch.readCount, 4);
      expect(batch.periodStart, DateTime.utc(2026, 9, 26));
      expect(batch.periodEnd, DateTime.utc(2026, 10, 20));
      final rows = await batchRows(batchId);
      expect(rows, hasLength(4));
      expect(rows.every((r) => r.recordStatus == RecordStatus.staging), isTrue);
    });

    test('R6/R7.1 nome limpo e categoria pelas regras de sistema', () async {
      final rows = await batchRows(await started(octoberFile));
      final uber = rows.singleWhere((r) => r.amountCents == -2500);
      expect(uber.cleanDescription, 'Uber');
      expect(uber.categoryId, categories[SystemCategory.transport]);
      expect(uber.originalDescription, 'Uber *Trip');
    });

    test('R4.3 staging não aparece nos números', () async {
      await launch(3750, DateTime.utc(2026, 10, 4));
      await started(octoberFile);
      expect(await octoberSpent(), 3750);
    });

    test('R4.7 só um lote em staging por vez', () async {
      final batchId = await started(octoberFile);
      final again = await receive.start(cardCsv(['2026-10-01,Outra,1.00']));
      expect((again as ReceivePending).batchId, batchId);
    });

    test('R5.1 arquivo já recebido não cria lote', () async {
      await confirmation.confirm(await started(octoberFile));
      final again = await receive.start(octoberFile);
      expect(again, isA<ReceiveAlreadyReceived>());
      expect(await db.select(db.importBatches).get(), hasLength(1));
    });

    test('formato não reconhecido não cria lote', () async {
      final outcome = await receive.start(
        StatementFile('x.csv', utf8.encode('a,b\n1,2\n')),
      );
      expect(outcome, isA<ReceiveUnsupported>());
      expect(await db.select(db.importBatches).get(), isEmpty);
    });

    test('R4.2 dois cartões Nubank: o usuário escolhe', () async {
      final other = await AccountsRepository(db).create(
        name: 'Nubank Cartão 2',
        institution: Institution.nubank,
        kind: AccountKind.creditCard,
      );
      final outcome = await receive.start(octoberFile) as ReceiveNeedsAccount;
      expect(outcome.candidates.map((a) => a.id), containsAll([card, other]));
      final started = await receive.startWithAccount(
        outcome.file,
        outcome.statement,
        other,
      );
      final batch = await db.select(db.importBatches).getSingle();
      expect((started as ReceiveStarted).batchId, batch.id);
      expect(batch.accountId, other);
    });

    test('R4.2 sem conta compatível: cria a conta do arquivo', () async {
      final account = StatementFile(
        'extrato.csv',
        utf8.encode(
          'Data,Valor,Identificador,Descrição\n'
          '09/10/2026,-45.00,a1,Compra no débito - BARBEARIA SEU ZE\n',
        ),
      );
      final outcome = await receive.start(account) as ReceiveNeedsAccount;
      expect(outcome.candidates, isEmpty);
      await receive.startWithNewAccount(
        outcome.file,
        outcome.statement,
        name: 'Nubank Conta',
      );
      final created = (await AccountsRepository(
        db,
      ).active()).singleWhere((a) => a.name == 'Nubank Conta');
      expect(created.kind, AccountKind.checking);
      expect(created.institution, Institution.nubank);
    });
  });

  group('R4.2 conta do arquivo e conta sugerida pelo botão Receber', () {
    AccountsRepository accounts() => AccountsRepository(db);

    Future<String> checking(String name, {String? fileAccountId}) async {
      final id = await accounts().create(
        name: name,
        institution: Institution.bancoDoBrasil,
        kind: AccountKind.checking,
      );
      if (fileAccountId != null) {
        await accounts().setFileAccountId(id, fileAccountId);
      }
      return id;
    }

    Future<String?> batchAccount() async =>
        (await db.select(db.importBatches).getSingle()).accountId;

    test(
      'dois cartões do banco: vale a conta sugerida, sem perguntar',
      () async {
        final other = await accounts().create(
          name: 'Nubank Cartão 2',
          institution: Institution.nubank,
          kind: AccountKind.creditCard,
        );
        final outcome = await receive.start(
          octoberFile,
          suggestedAccountId: other,
        );
        expect(outcome, isA<ReceiveStarted>());
        expect(await batchAccount(), other);
      },
    );

    test('o banco do arquivo vence a sugestão de outro banco', () async {
      final bbCard = await accounts().create(
        name: 'BB Cartão',
        institution: Institution.bancoDoBrasil,
        kind: AccountKind.creditCard,
      );
      await receive.start(octoberFile, suggestedAccountId: bbCard);
      expect(await batchAccount(), card);
    });

    test('sugestão de outro banco sem conta do arquivo: pergunta', () async {
      await db.delete(db.accounts).go();
      final bbCard = await accounts().create(
        name: 'BB Cartão',
        institution: Institution.bancoDoBrasil,
        kind: AccountKind.creditCard,
      );
      final outcome = await receive.start(
        octoberFile,
        suggestedAccountId: bbCard,
      );
      expect(outcome, isA<ReceiveNeedsAccount>());
    });

    test('sugestão de outro tipo de conta: pergunta', () async {
      final outcome = await receive.start(
        ofxFile(bankId: '001', accountId: '111'),
        suggestedAccountId: card,
      );
      expect(outcome, isA<ReceiveNeedsAccount>());
    });

    test('a conta do arquivo (ACCTID) vence a sugestão', () async {
      final known = await checking('BB Conta', fileAccountId: '111');
      final other = await checking('BB Conta 2');
      await receive.start(
        ofxFile(bankId: '001', accountId: '111'),
        suggestedAccountId: other,
      );
      expect(await batchAccount(), known);
    });

    test('ACCTID diferente do lembrado na conta sugerida: pergunta', () async {
      final suggested = await checking('BB Conta', fileAccountId: '111');
      await checking('BB Conta 2');
      final outcome = await receive.start(
        ofxFile(bankId: '001', accountId: '222'),
        suggestedAccountId: suggested,
      );
      expect(outcome, isA<ReceiveNeedsAccount>());
    });

    test('banco que o arquivo não identifica: vale a sugestão', () async {
      final suggested = await checking('BB Conta');
      await receive.start(
        ofxFile(bankId: '999', accountId: '111'),
        suggestedAccountId: suggested,
      );
      expect(await batchAccount(), suggested);
    });

    Future<String> otherBank(String name) => accounts().create(
      name: name,
      institution: Institution.other,
      kind: AccountKind.checking,
    );

    test('banco não identificado: a conta de "outro banco" não vence a '
        'sugestão', () async {
      final suggested = await checking('BB Conta');
      await otherBank('Inter');
      await receive.start(
        ofxFile(bankId: '999', accountId: '111'),
        suggestedAccountId: suggested,
      );
      expect(await batchAccount(), suggested);
    });

    test('banco não identificado, sem sugestão: pergunta, mesmo com uma só '
        'conta de "outro banco"', () async {
      await otherBank('Inter');
      final outcome = await receive.start(
        ofxFile(bankId: '999', accountId: '111'),
      );
      expect(outcome, isA<ReceiveNeedsAccount>());
    });

    test('conta única do banco com ACCTID diferente: pergunta, e a escolha '
        'fica lembrada', () async {
      final only = await checking('BB Conta', fileAccountId: '111');
      final outcome =
          await receive.start(ofxFile(bankId: '001', accountId: '222'))
              as ReceiveNeedsAccount;
      expect(outcome.candidates.map((a) => a.id), [only]);
      expect(await db.select(db.importBatches).get(), isEmpty);

      await receive.startWithAccount(outcome.file, outcome.statement, only);
      expect((await accounts().byId(only))!.fileAccountId, '222');
    });

    test(
      'conta única do banco sem ACCTID lembrado: segue direto e lembra',
      () async {
        final only = await checking('BB Conta');
        final outcome = await receive.start(
          ofxFile(bankId: '001', accountId: '111'),
        );
        expect(outcome, isA<ReceiveStarted>());
        expect((await accounts().byId(only))!.fileAccountId, '111');
      },
    );
  });

  test('R2.1 sem cartão cadastrado, pagamento de fatura do extrato vira '
      '"Fatura não detalhada"', () async {
    await db.delete(db.accounts).go();
    await AccountsRepository(db).create(
      name: 'Nubank Conta',
      institution: Institution.nubank,
      kind: AccountKind.checking,
    );
    final batchId = await started(
      StatementFile(
        'extrato.csv',
        utf8.encode(
          'Data,Valor,Identificador,Descrição\n'
          '07/10/2026,-1500.00,a1,Pagamento de fatura\n',
        ),
      ),
    );
    final bill = (await batchRows(batchId)).single;
    expect(bill.type, TransactionType.purchase);
    expect(bill.categoryId, categories[SystemCategory.undetailedBill]);
  });

  group('Etapa 3 Conciliar (R11)', () {
    late String cinema;
    late String bar;
    late String online;
    late String sneakers;

    setUp(() async {
      cinema = await launch(3750, DateTime.utc(2026, 10, 4));
      bar = await launch(
        8000,
        DateTime.utc(2026, 10, 12),
        description: 'Bar do Zé',
      );
      online = await launch(
        15000,
        DateTime.utc(2026, 10, 10),
        category: SystemCategory.shopping,
      );
      sneakers = await launch(
        30000,
        DateTime.utc(2026, 10, 28),
        category: SystemCategory.shopping,
      );
    });

    test(
      'R11.1–R11.9 as quatro seções e quem aguarda a próxima fatura',
      () async {
        final batchId = await started(octoberFile);
        await reconciliation.ensureReconciled(batchId);
        final staged = await reconciliation.read(batchId);

        expect(staged.automatic.single.manual.id, cinema);
        final suggested = staged.suggested.single;
        expect(suggested.manual.id, bar);
        expect(suggested.pair.spendDifferenceCents, 800);
        expect(staged.notFound.single.id, online);
        expect(staged.notLaunched.single.originalDescription, 'Ifd*Ifood');
        expect(staged.awaitingNext.single.id, sneakers);
      },
    );

    test(
      'R11.9 Pix a terceiros é não lançado; transferência própria, não',
      () async {
        final batchId = await started(octoberFile);
        await reconciliation.ensureReconciled(batchId);
        final ifood = (await reconciliation.read(batchId)).notLaunched.single;
        Future<List<String>> after(bool ownTransfer) async {
          await (db.update(
            db.transactions,
          )..where((t) => t.id.equals(ifood.id))).write(
            TransactionsCompanion(
              type: const Value(TransactionType.transferOut),
              ownTransfer: Value(ownTransfer),
            ),
          );
          final staged = await reconciliation.read(batchId);
          return [for (final r in staged.notLaunched) r.id];
        }

        expect(await after(false), [ifood.id]);
        expect(await after(true), isEmpty);
      },
    );

    test('R4.3 o par em staging não tira o manual das somas', () async {
      final before = await octoberSpent();
      final batchId = await started(octoberFile);
      await reconciliation.ensureReconciled(batchId);
      expect(await octoberSpent(), before);
      expect(
        (await row(cinema)).reconciliationStatus,
        ReconciliationStatus.awaiting,
      );
    });

    test('R4.8 a recusa de um par sobrevive a reabrir o recebimento', () async {
      final batchId = await started(octoberFile);
      await reconciliation.ensureReconciled(batchId);
      final imported = (await reconciliation.read(batchId)).suggested.single;
      await reconciliation.setPairDeclined(
        imported.imported.id,
        declined: true,
      );
      await reconciliation.ensureReconciled(batchId);
      expect(
        (await reconciliation.read(batchId)).suggested.single.declined,
        isTrue,
      );
    });

    test('Trocar a conta refaz a conciliação', () async {
      final batchId = await started(octoberFile);
      await reconciliation.ensureReconciled(batchId);
      final other = await AccountsRepository(db).create(
        name: 'BB Cartão',
        institution: Institution.bancoDoBrasil,
        kind: AccountKind.creditCard,
      );
      await receive.changeAccount(batchId, other);
      final batch = (await db.select(db.importBatches).getSingle());
      expect(batch.accountId, other);
      expect(batch.reconciledAt, isNull);
      final rows = await batchRows(batchId);
      expect(rows.every((r) => r.accountId == other), isTrue);
      expect(rows.every((r) => r.reconciledWithId == null), isTrue);
    });

    test('R4.4 descartar apaga o lote e não toca em nenhum manual', () async {
      final batchId = await started(octoberFile);
      await reconciliation.ensureReconciled(batchId);
      await receive.discard(batchId);
      expect(await batchRows(batchId), isEmpty);
      expect(
        (await db.select(db.importBatches).getSingle()).status,
        BatchStatus.discarded,
      );
      for (final id in [cinema, bar, online]) {
        expect(
          (await row(id)).reconciliationStatus,
          ReconciliationStatus.awaiting,
        );
      }
    });

    group('Etapa 5 Confirmar', () {
      late String batchId;

      setUp(() async {
        batchId = await started(octoberFile);
        await reconciliation.ensureReconciled(batchId);
      });

      test('resumo: novos, unidos, ajustes (R11.7) e regras (R7.5)', () async {
        final summary = await confirmation.summary(batchId);
        expect(summary.newCount, 2);
        expect(summary.mergedCount, 2);
        expect(summary.adjustments.count, 1);
        expect(summary.adjustments.totalCents, 800);
        expect(summary.newRules.map((r) => r.pattern), contains('PAG*BARDOZE'));
        expect(summary.months[october]!.status, MonthStatus.inProgress);
      });

      test('F02 o par une com o valor do banco e o nome e a categoria do '
          'manual', () async {
        await confirmation.confirm(batchId);
        final manual = await row(bar);
        expect(manual.reconciliationStatus, ReconciliationStatus.reconciled);
        final imported = await row(manual.reconciledWithId!);
        expect(imported.amountCents, -8800);
        expect(imported.cleanDescription, 'Bar do Zé');
        expect(imported.categoryId, categories[SystemCategory.leisure]);
        expect(imported.reconciledWithId, bar);
        expect(imported.pairKind, PairKind.suggested);
        expect(imported.recordStatus, RecordStatus.confirmed);
        final rules = await db.select(db.merchantRules).get();
        expect(
          rules.singleWhere((r) => r.pattern == 'PAG*BARDOZE').origin,
          RuleOrigin.learned,
        );
      });

      test('F01 nada conta duas vezes depois de confirmar', () async {
        await confirmation.confirm(batchId);
        // Arquivo (45,90 + 37,50 + 88,00 + 25,00 = 196,40, mas o iFood é de
        // setembro) + manuais sem par: compra online e tênis.
        expect(await octoberSpent(), 3750 + 8800 + 2500 + 15000 + 30000);
      });

      test('R11.8 F03/F05 dentro do período vira "Não encontrado"; depois, '
          'continua aguardando', () async {
        await confirmation.confirm(batchId);
        expect(
          (await row(online)).reconciliationStatus,
          ReconciliationStatus.notFound,
        );
        expect(
          (await row(sneakers)).reconciliationStatus,
          ReconciliationStatus.awaiting,
        );
      });

      test('par recusado: os dois contam separados', () async {
        final pair = (await reconciliation.read(batchId)).suggested.single;
        await reconciliation.setPairDeclined(pair.imported.id, declined: true);
        await confirmation.confirm(batchId);
        expect(
          (await row(bar)).reconciliationStatus,
          ReconciliationStatus.notFound,
        );
        expect((await row(pair.imported.id)).reconciledWithId, isNull);
        expect(await octoberSpent(), 3750 + 8800 + 2500 + 15000 + 30000 + 8000);
      });

      test(
        'R12 o lote confirmado avança a cobertura e sai do staging',
        () async {
          await confirmation.confirm(batchId);
          final batch = await db.select(db.importBatches).getSingle();
          expect(batch.status, BatchStatus.confirmed);
          expect(batch.confirmedAt, today);
          expect(
            (await transactions.byBatch(
              batchId,
            )).every((r) => r.recordStatus == RecordStatus.confirmed),
            isTrue,
          );
        },
      );

      test('F07 desfazer apaga o lote e devolve os manuais', () async {
        final before = await octoberSpent();
        await confirmation.confirm(batchId);
        final preview = await history.undoPreview(batchId);
        expect(preview.importedCount, 4);
        expect(preview.restoredCount, 2);

        await history.undo(batchId);
        expect(await batchRows(batchId), isEmpty);
        for (final id in [cinema, bar, online, sneakers]) {
          expect(
            (await row(id)).reconciliationStatus,
            ReconciliationStatus.awaiting,
          );
        }
        expect(await octoberSpent(), before);
        expect(
          (await db.select(db.importBatches).getSingle()).status,
          BatchStatus.undone,
        );
      });
    });
  });

  test('R7.4 sem categoria vai para "Outros" ao confirmar', () async {
    final batchId = await started(
      cardCsv(['2026-10-08,Padaria Sao Jose,18.40']),
    );
    expect((await confirmation.summary(batchId)).uncategorizedCount, 1);
    await confirmation.confirm(batchId);
    expect(
      (await batchRows(batchId)).single.categoryId,
      categories[SystemCategory.other],
    );
  });

  test('R5.3 "Já existe" vem desmarcado e não entra de novo', () async {
    await confirmation.confirm(
      await started(cardCsv(['2026-10-14,Posto Shell,214.90'])),
    );
    final batchId = await started(
      cardCsv(['2026-10-14,Posto Shell,214.90', '2026-10-15,Padaria,10.00']),
    );
    final repeated = (await batchRows(
      batchId,
    )).singleWhere((r) => r.amountCents == -21490);
    expect(repeated.duplicateFlag, DedupFlag.alreadyExists);
    expect(repeated.includedInBatch, isFalse);
    expect((await confirmation.summary(batchId)).discardedCount, 1);

    await confirmation.confirm(batchId);
    expect(await batchRows(batchId), hasLength(1));
    expect(await octoberSpent(), 21490 + 1000);
  });

  group('R4.10 "Esqueceu algo?"', () {
    test('entra em staging, fora das somas e fora da conciliação', () async {
      final batchId = await started(cardCsv(['2026-10-13,Barbeiro,45.00']));
      final wallet = await AccountsRepository(db).wallet();
      final added = await launch(
        4500,
        DateTime.utc(2026, 10, 13),
        account: wallet.id,
        batchId: batchId,
      );
      final cardAdded = await launch(
        4500,
        DateTime.utc(2026, 10, 13),
        batchId: batchId,
      );
      expect((await row(added)).recordStatus, RecordStatus.staging);
      expect(await octoberSpent(), 0);

      await reconciliation.ensureReconciled(batchId);
      final staged = await reconciliation.read(batchId);
      expect(staged.pairs, isEmpty);
      expect(
        staged.addedManuals.map((r) => r.id),
        containsAll([added, cardAdded]),
      );

      await confirmation.confirm(batchId);
      expect((await row(added)).recordStatus, RecordStatus.confirmed);
      expect(await octoberSpent(), 4500 * 3);
    });

    test('segue o lote descartado', () async {
      final batchId = await started(cardCsv(['2026-10-13,Barbeiro,45.00']));
      final added = await launch(
        4500,
        DateTime.utc(2026, 10, 13),
        batchId: batchId,
      );
      await receive.discard(batchId);
      expect(await transactions.byId(added), isNull);
    });
  });

  group('R11.5 parcelas', () {
    test('F06 lançado parcelado, veio à vista: as irmãs também saem das '
        'somas e voltam no desfazer', () async {
      final first = await launch(
        120000,
        DateTime.utc(2026, 10, 15),
        category: SystemCategory.shopping,
        installments: 10,
      );
      final group = (await row(first)).installmentGroupId!;
      final batchId = await started(cardCsv(['2026-10-15,Magalu,1200.00']));
      await reconciliation.ensureReconciled(batchId);
      expect(
        (await reconciliation.read(batchId)).suggested.single.pair.warning,
        PairWarning.launchedInInstallmentsCameLumpSum,
      );
      await confirmation.confirm(batchId);

      final siblings = await transactions.byInstallmentGroup(group);
      expect(siblings, hasLength(10));
      expect(
        siblings.every(
          (r) => r.reconciliationStatus == ReconciliationStatus.reconciled,
        ),
        isTrue,
      );
      expect(await octoberSpent(), 120000);
      final november = YearMonth(2026, 11);
      expect(
        summarizeMonth(
          november,
          await transactions.ledgerFor(november),
        ).spentCents,
        0,
      );

      await history.undo(batchId);
      expect(
        (await transactions.byInstallmentGroup(group)).every(
          (r) => r.reconciliationStatus == ReconciliationStatus.awaiting,
        ),
        isTrue,
      );
    });

    test(
      'R8.2 a parcela seguinte reaproveita o grupo do lote anterior',
      () async {
        final first = await started(cardCsv(['2026-10-15,Loja X 1/10,120.00']));
        await confirmation.confirm(first);
        final groupId = (await batchRows(first)).single.installmentGroupId;
        expect(groupId, isNotNull);

        final second = await started(
          cardCsv(['2026-10-15,Loja X 2/10,120.00']),
        );
        await confirmation.confirm(second);
        expect((await batchRows(second)).single.installmentGroupId, groupId);
        expect(await db.select(db.installmentGroups).get(), hasLength(1));
      },
    );
  });

  test('R10.8 impacto nos tetos já sem contar o manual unido', () async {
    await db
        .into(db.budgets)
        .insert(
          BudgetsCompanion.insert(
            id: 'b1',
            categoryId: categories[SystemCategory.leisure]!,
            kind: BudgetKind.fixedAmount,
            amountCents: const Value(12000),
            validFrom: YearMonth(2026, 1),
          ),
        );
    await launch(8000, DateTime.utc(2026, 10, 12), description: 'Bar do Zé');
    final batchId = await started(
      cardCsv(['2026-10-12,PAG*BARDOZE,88.00', '2026-10-13,Cinemark,37.50']),
    );
    await reconciliation.ensureReconciled(batchId);
    final impact = (await confirmation.summary(batchId)).budgets.single;
    expect(impact.month, october);
    expect(impact.preview.before.spentCents, 8000);
    expect(impact.preview.after.spentCents, 8800 + 3750);
    expect(impact.preview.before.band, BudgetBand.within);
    expect(impact.preview.after.band, BudgetBand.exceeded);
  });
}
