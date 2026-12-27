import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/budgets/data/budgets_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/data_wipe.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/security/presentation/lock_screen.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/fake_authenticator.dart';
import '../support/fake_home_widget_bridge.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

class _GatedBudgets extends BudgetsRepository {
  _GatedBudgets(super.db);

  Completer<void>? gate;
  Object? error;

  @override
  Future<List<Budget>> all() async {
    if (gate case final gate?) await gate.future;
    if (error case final error?) throw error;
    return super.all();
  }
}

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late FakeHomeWidgetBridge bridge;
  late Map<SystemCategory, String> cat;
  late String accountId;

  setUp(() {
    db = openTestDatabase();
    bridge = FakeHomeWidgetBridge();
  });

  Future<void> budget(SystemCategory category, int cents) =>
      BudgetsRepository(db).insert(
        Budget(
          id: 'teto-${category.name}',
          categoryId: cat[category]!,
          kind: BudgetKind.fixedAmount,
          amountCents: cents,
          validFrom: YearMonth(2026, 1),
        ),
      );

  Future<void> spend(
    String id,
    int cents, {
    SystemCategory category = SystemCategory.leisure,
    DateTime? date,
    RecordStatus recordStatus = RecordStatus.confirmed,
    ReconciliationStatus status = ReconciliationStatus.awaiting,
    String? reconciledWithId,
  }) {
    final day = date ?? DateTime.utc(2026, 10, 10);
    return db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: id,
            accountId: accountId,
            origin: TransactionOrigin.manual,
            purchaseDate: day,
            competence: YearMonth.of(day),
            cleanDescription: id,
            amountCents: -cents,
            type: TransactionType.purchase,
            categoryId: Value(cat[category]!),
            recordStatus: recordStatus,
            reconciliationStatus: Value(status),
            reconciledWithId: Value(reconciledWithId),
            createdAt: testToday,
          ),
        );
  }

  Future<void> remove(String id) =>
      (db.delete(db.transactions)..where((t) => t.id.equals(id))).go();

  Future<void> seed() async {
    cat = await CategoriesRepository(db).systemIds();
    accountId = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      closingDay: 25,
      dueDay: 2,
      now: DateTime.utc(2026),
    );
    await budget(SystemCategory.leisure, 100000);
    await budget(SystemCategory.restaurants, 35000);
    await spend('cinema', 60000);
    await spend('jantar', 21240, category: SystemCategory.restaurants);
  }

  const total = 'R\$ 812,40 de R\$ 1.350,00';

  Future<void> open(
    WidgetTester tester, {
    DateTime Function()? clock,
    FakeAuthenticator? authenticator,
    bool onboarded = true,
    _GatedBudgets? budgets,
  }) => pumpApp(
    tester,
    db,
    clock: clock,
    authenticator: authenticator,
    onboarded: onboarded,
    homeWidget: bridge,
    overrides: [
      if (budgets != null) budgetsRepositoryProvider.overrideWithValue(budgets),
    ],
  );

  Future<void> resume(WidgetTester tester) =>
      background(tester, whileAway: () async {});

  testWidgets('R21.1 o widget recebe o gasto e os tetos do Acompanhados', (
    tester,
  ) async {
    await seed();
    await open(tester);

    expect(find.text(total), findsOneWidget);
    expect(bridge.calls.single!.value, total);
    expect(bridge.calls.single!.title, 'Outubro');
    expect(bridge.calls.single!.month, YearMonth(2026, 10));
    expect(bridge.calls.single!.percent, 60);
    expect(bridge.calls.single!.band, BudgetBand.within);
    await unmountApp(tester);
  });

  testWidgets('R21.1 R11 R4.3 R15 conciliado, staging e aporte não entram', (
    tester,
  ) async {
    await seed();
    await CategoriesRepository(
      db,
    ).setTracked(investmentCategoryId, tracked: true);
    await spend(
      'conciliado',
      11100,
      status: ReconciliationStatus.reconciled,
      reconciledWithId: 'cinema',
    );
    await spend('staging', 22200, recordStatus: RecordStatus.staging);
    await spend('aporte', 33300, category: SystemCategory.investment);
    await open(tester);

    expect(bridge.calls.last!.value, total);
    await unmountApp(tester);
  });

  testWidgets('R21.2 salvar e excluir um lançamento publica de novo', (
    tester,
  ) async {
    await seed();
    await open(tester);

    await spend('show', 10000);
    await settle(tester);
    expect(bridge.calls, hasLength(2));
    expect(bridge.calls.last!.value, 'R\$ 912,40 de R\$ 1.350,00');

    await remove('show');
    await settle(tester);
    expect(bridge.calls, hasLength(3));
    expect(bridge.calls.last!.value, total);
    await unmountApp(tester);
  });

  testWidgets('R21.3 ligar o modo discreto publica na hora sem número', (
    tester,
  ) async {
    await seed();
    await open(tester);

    await tester.tap(find.byTooltip('Ocultar valores'));
    await settle(tester);
    expect(bridge.calls.last!.value, 'R\$ ••••');
    expect(bridge.calls.last!.percent, isNull);
    expect(bridge.calls.last!.band, isNull);

    await tester.tap(find.byTooltip('Mostrar valores'));
    await settle(tester);
    expect(bridge.calls.last!.value, total);
    expect(bridge.calls.last!.percent, 60);
    await unmountApp(tester);
  });

  testWidgets('R21.1 olhar outro mês no Início não muda o widget', (
    tester,
  ) async {
    await seed();
    await spend('setembro', 99900, date: DateTime.utc(2026, 9, 10));
    await open(tester);

    await tester.tap(find.byTooltip('Mês anterior'));
    await settle(tester);
    expect(bridge.calls, hasLength(1));

    await spend('show', 10000);
    await settle(tester);
    expect(bridge.calls.last!.month, YearMonth(2026, 10));
    expect(bridge.calls.last!.value, 'R\$ 912,40 de R\$ 1.350,00');
    await unmountApp(tester);
  });

  testWidgets('R21.4 a virada do mês publica o mês novo ao retomar', (
    tester,
  ) async {
    await seed();
    var now = testToday;
    await open(tester, clock: () => now);

    now = DateTime.utc(2026, 11, 1, 12);
    await resume(tester);

    expect(bridge.calls.last!.month, YearMonth(2026, 11));
    expect(bridge.calls.last!.title, 'Novembro');
    expect(bridge.calls.last!.value, 'R\$ 0,00 de R\$ 1.350,00');
    await unmountApp(tester);
  });

  testWidgets('R21.2 retomar publica mesmo sem mudança', (tester) async {
    await seed();
    await open(tester);

    await resume(tester);

    expect(bridge.calls, hasLength(2));
    expect(bridge.calls.last, bridge.calls.first);
    await unmountApp(tester);
  });

  testWidgets('R21.2 com o onboarding por fazer só manda clear', (
    tester,
  ) async {
    await seed();
    await open(tester, onboarded: false);

    await spend('show', 10000);
    await settle(tester);

    expect(bridge.calls, [null]);
    await unmountApp(tester);
  });

  testWidgets('R13.6 apagar tudo manda clear', (tester) async {
    await seed();
    await open(tester);

    await wipeAllData(db);
    await settle(tester);

    expect(bridge.calls, hasLength(2));
    expect(bridge.calls.last, isNull);
    await unmountApp(tester);
  });

  testWidgets('R21.2 com o app bloqueado o resumo continua saindo', (
    tester,
  ) async {
    await seed();
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(biometricsEnabled: Value(true)));
    await open(tester, authenticator: FakeAuthenticator()..hold = true);

    expect(find.byType(LockScreen), findsOneWidget);
    expect(bridge.calls.last!.value, total);

    await spend('show', 10000);
    await settle(tester);
    expect(bridge.calls.last!.value, 'R\$ 912,40 de R\$ 1.350,00');
    await unmountApp(tester);
  });

  testWidgets('R21.2 falha do canal não derruba o app nem a próxima', (
    tester,
  ) async {
    await seed();
    bridge.error = StateError('canal');
    await open(tester);
    expect(find.text(total), findsOneWidget);

    bridge.error = null;
    await spend('show', 10000);
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(bridge.calls.last!.value, 'R\$ 912,40 de R\$ 1.350,00');
    await unmountApp(tester);
  });

  testWidgets('R21.2 depois de falhar, o mesmo resumo é mandado de novo', (
    tester,
  ) async {
    await seed();
    await open(tester);

    bridge.error = StateError('canal');
    await spend('show', 10000);
    await settle(tester);
    bridge.error = null;
    await CategoriesRepository(
      db,
    ).setTracked(cat[SystemCategory.shopping]!, tracked: false);
    await settle(tester);

    expect(bridge.calls, hasLength(3));
    expect(bridge.calls.last, bridge.calls[1]);
    await unmountApp(tester);
  });

  testWidgets('R21.3 publicação que falhou não segura a volta do discreto', (
    tester,
  ) async {
    await seed();
    await open(tester);
    await tester.tap(find.byTooltip('Ocultar valores'));
    await settle(tester);

    bridge.error = StateError('canal');
    await tester.tap(find.byTooltip('Mostrar valores'));
    await settle(tester);
    bridge.error = null;
    await tester.tap(find.byTooltip('Ocultar valores'));
    await settle(tester);

    expect(bridge.calls, hasLength(4));
    expect(bridge.calls.last!.value, 'R\$ ••••');
    await unmountApp(tester);
  });

  testWidgets('R21.2 definir um teto publica de novo', (tester) async {
    await seed();
    await open(tester);

    await budget(SystemCategory.shopping, 15000);
    await settle(tester);

    expect(bridge.calls.last!.value, 'R\$ 812,40 de R\$ 1.500,00');
    expect(bridge.calls.last!.percent, 54);
    await unmountApp(tester);
  });

  testWidgets('R21.3 discreto mudado direto no banco não vaza número', (
    tester,
  ) async {
    await seed();
    await open(tester);

    await db.customStatement('UPDATE app_settings SET discreet_mode = 1');
    await resume(tester);

    expect(bridge.calls.last!.value, 'R\$ ••••');
    expect(bridge.calls.last!.percent, isNull);
    await unmountApp(tester);
  });

  testWidgets('R21.3 o ajuste é lido por último, antes de publicar', (
    tester,
  ) async {
    await seed();
    final budgets = _GatedBudgets(db);
    await open(tester, budgets: budgets);

    budgets.gate = Completer<void>();
    await resume(tester);
    await db.customStatement('UPDATE app_settings SET discreet_mode = 1');
    budgets.gate!.complete();
    await settle(tester);

    expect(bridge.calls, hasLength(2));
    expect(bridge.calls.last!.value, 'R\$ ••••');
    await unmountApp(tester);
  });

  testWidgets('R21.2 um publish antigo nunca chega depois de um clear', (
    tester,
  ) async {
    await seed();
    await open(tester);

    final slow = bridge.pending = Completer<void>();
    await spend('show', 10000);
    await settle(tester);
    await wipeAllData(db);
    await settle(tester);
    expect(bridge.calls, hasLength(2));

    bridge.pending = null;
    slow.complete();
    await settle(tester);

    expect(bridge.calls, hasLength(3));
    expect(bridge.calls.last, isNull);
    await unmountApp(tester);
  });

  testWidgets('R21.2 erro na leitura mantém o último resumo', (tester) async {
    await seed();
    final budgets = _GatedBudgets(db);
    await open(tester, budgets: budgets);

    budgets.error = StateError('leitura');
    await spend('show', 10000);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(bridge.calls.single!.value, total);

    budgets.error = null;
    await resume(tester);
    expect(bridge.calls.last!.value, 'R\$ 912,40 de R\$ 1.350,00');
    await unmountApp(tester);
  });
}
