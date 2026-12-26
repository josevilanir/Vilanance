import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/people/data/people_repository.dart';
import 'package:vilanance/people/data/text_sharer.dart';
import 'package:vilanance/people/presentation/person_screen.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/shell/router.dart';

import '../support/app_fonts.dart';
import '../support/fake_text_sharer.dart';
import '../support/pump_app.dart';
import '../support/share_fixtures.dart';
import '../support/test_database.dart';
import '../support/text_layout.dart';

const _discreetNotice = 'Para cobrar, desligue o modo discreto.';

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  late AppDatabase db;
  late PeopleRepository people;
  late FakeTextSharer sharer;
  late String account;
  late String ana;
  late String bia;

  setUp(() async {
    db = openTestDatabase();
    people = PeopleRepository(db);
    sharer = FakeTextSharer();
    account = await AccountsRepository(db).create(
      name: 'Conta Secreta',
      institution: Institution.other,
      kind: AccountKind.wallet,
      now: DateTime.utc(2026),
    );
    ana = await people.create(name: 'Ana', now: DateTime.utc(2026, 1, 1));
    bia = await people.create(name: 'Bia', now: DateTime.utc(2026, 1, 2));
  });

  Future<void> entry(
    String id, {
    required int cents,
    required Map<String, int> shares,
    required DateTime date,
    bool income = false,
    TransactionType? type,
    (int, int, DateTime)? installment,
    String? description,
    String original = 'PAG*XPTO 4412',
  }) async {
    await insertManualEntry(
      db,
      id: id,
      accountId: account,
      cents: cents,
      date: date,
      income: income,
      type: type,
      description: description ?? id,
    );
    await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        note: const Value('nota particular'),
        originalDescription: Value(original),
        installmentNumber: Value(installment?.$1),
        installmentTotal: Value(installment?.$2),
        competence: Value(YearMonth.of(installment?.$3 ?? date)),
      ),
    );
    await people.replaceShares(id, [
      for (final MapEntry(:key, :value) in shares.entries)
        PersonShare(key, value),
    ]);
  }

  Future<void> purchase(String id, int share, DateTime date) =>
      entry(id, cents: share, shares: {ana: -share}, date: date);

  Future<void> payment(int cents, DateTime date) => entry(
    'Pix de Fulano',
    cents: cents,
    shares: {ana: cents},
    date: date,
    income: true,
  );

  Future<void> mixedHistory() async {
    await purchase('Antiga', 3000, DateTime.utc(2026, 7, 3));
    await payment(3000, DateTime.utc(2026, 7, 20));
    await entry(
      'Feira',
      cents: 12000,
      shares: {ana: -4000, bia: -3300},
      date: DateTime.utc(2026, 9, 10),
    );
    await entry(
      'Loja',
      cents: 2000,
      shares: {ana: 1000},
      date: DateTime.utc(2026, 9, 12),
      income: true,
      type: TransactionType.refund,
    );
    for (final (number, month) in [(3, 10), (4, 11)]) {
      await entry(
        number == 3 ? 'Sofá' : 'Sofá futuro',
        cents: 10000,
        shares: {ana: -10000},
        date: DateTime.utc(2026, 8, 12),
        installment: (number, 10, DateTime.utc(2026, month)),
      );
    }
    await entry(
      'Pix parcial',
      cents: 2500,
      shares: {ana: 2500},
      date: DateTime.utc(2026, 10, 15),
      income: true,
    );
  }

  Future<void> open(WidgetTester tester, {DateTime Function()? clock}) async {
    await pumpApp(tester, db, textSharer: sharer, clock: clock);
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(VilananceApp)),
      ).read(routerProvider).push(Routes.person(ana)),
    );
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> setDiscreet({required bool on}) => SettingsRepository(
    db,
  ).update(AppSettingsCompanion(discreetMode: Value(on)));

  final charge = find.widgetWithText(FilledButton, 'Cobrar');
  final share = find.widgetWithText(FilledButton, 'Compartilhar');
  final preview = find.byKey(const Key('charge-preview'));

  String shown(WidgetTester tester) => tester.widget<Text>(preview).data!;

  testWidgets('R19.9 a prévia é o texto enviado, só com o que é da Ana e está '
      'em aberto', (tester) async {
    await mixedHistory();
    await open(tester);
    await tap(tester, charge);

    const expected =
        'Ana, até este mês ficou R\$ 105,00:\n'
        '\n'
        '10/09/2026 · Feira · R\$ 40,00\n'
        '12/09/2026 · Estorno de Loja · -R\$ 10,00\n'
        '12/08/2026 · Sofá (3/10) · R\$ 100,00\n'
        '15/10/2026 · Pagamento · -R\$ 25,00\n'
        '\n'
        'Ainda vem R\$ 100,00 em parcelas futuras, fora deste valor.';
    expect(shown(tester), expected);
    expect(sharer.texts, isEmpty);

    await tap(tester, share);

    expect(sharer.texts, [expected]);
    for (final secret in [
      'Bia',
      '33,00',
      '47,00',
      '120,00',
      'Conta Secreta',
      'nota particular',
      'XPTO',
      'Pix',
      'Antiga',
    ]) {
      expect(sharer.texts.single, isNot(contains(secret)));
    }
    expect(preview, findsNothing);
    expect(find.byType(PersonScreen), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.9 categoria e nome do favorecido do Pix não saem', (
    tester,
  ) async {
    const pix =
        'Transferência enviada pelo Pix - FULANO DE TAL - •••.123.456-•• - '
        'NU PAGAMENTOS - IP (0260) Agência: 1 Conta: 2-2';
    await entry(
      'a',
      cents: 4000,
      shares: {ana: -4000},
      date: DateTime.utc(2026, 9, 10),
      description: 'Saúde',
    );
    await entry(
      'b',
      cents: 5000,
      shares: {ana: -5000},
      date: DateTime.utc(2026, 9, 11),
      type: TransactionType.transferOut,
      description: resolveMerchant(pix, const []).cleanName,
      original: pix,
    );
    await open(tester);
    await tap(tester, charge);

    expect(
      shown(tester),
      'Ana, até este mês ficou R\$ 90,00:\n\n'
      '10/09/2026 · Compra · R\$ 40,00\n'
      '11/09/2026 · Pix ou transferência · R\$ 50,00',
    );
    await unmountApp(tester);
  });

  for (final (paid, bought) in [('a', 'b'), ('b', 'a')]) {
    testWidgets('R19.9 quitar e comprar no mesmo dia lista só a compra nova '
        '(pagamento $paid)', (tester) async {
      await purchase('Antiga', 3000, DateTime.utc(2026, 7, 3));
      final day = DateTime.utc(2026, 7, 20);
      await entry(
        paid,
        cents: 3000,
        shares: {ana: 3000},
        date: day,
        income: true,
      );
      await entry(
        bought,
        cents: 1000,
        shares: {ana: -1000},
        date: day,
        description: 'Nova',
      );
      await open(tester);
      await tap(tester, charge);

      expect(
        shown(tester),
        'Ana, até este mês ficou R\$ 10,00:\n\n'
        '20/07/2026 · Nova · R\$ 10,00',
      );
      await unmountApp(tester);
    });
  }

  testWidgets('R19.9 compra estornada no mesmo dia não esconde a dívida '
      'antiga', (tester) async {
    await purchase('Antiga', 3000, DateTime.utc(2026, 7, 3));
    final day = DateTime.utc(2026, 7, 20);
    await purchase('b', 3000, day);
    await entry(
      'a',
      cents: 3000,
      shares: {ana: 3000},
      date: day,
      income: true,
      type: TransactionType.refund,
    );
    await open(tester);
    await tap(tester, charge);

    expect(
      shown(tester),
      'Ana, até este mês ficou R\$ 30,00:\n\n'
      '03/07/2026 · Antiga · R\$ 30,00\n'
      '20/07/2026 · b · R\$ 30,00\n'
      '20/07/2026 · Estorno de a · -R\$ 30,00',
    );
    await unmountApp(tester);
  });

  testWidgets('R19.9 na virada do mês a prévia aberta passa a cobrar a '
      'parcela', (tester) async {
    var now = DateTime.utc(2026, 10, 31, 12);
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    await entry(
      'Sofá',
      cents: 10000,
      shares: {ana: -10000},
      date: DateTime.utc(2026, 8, 12),
      installment: (4, 10, DateTime.utc(2026, 11)),
    );
    await open(tester, clock: () => now);
    await tap(tester, charge);
    expect(shown(tester), contains('ficou R\$ 40,00'));

    await background(
      tester,
      whileAway: () async => now = DateTime.utc(2026, 11, 1, 12),
    );

    expect(shown(tester), contains('ficou R\$ 140,00'));
    expect(shown(tester), isNot(contains('parcelas futuras')));
    await unmountApp(tester);
  });

  testWidgets('T15 falha depois de fechar a folha ainda avisa', (tester) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    sharer
      ..pending = Completer<void>()
      ..error = const TextShareException('Recusado.');
    await open(tester);
    await tap(tester, charge);
    await tester.tap(share);
    await tester.pump();
    Navigator.of(tester.element(preview)).pop();
    await settle(tester);
    sharer.pending!.complete();
    await settle(tester);

    expect(find.text('Recusado.'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R19.9 sem parcela futura o texto não fala nelas', (
    tester,
  ) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    await open(tester);
    await tap(tester, charge);

    expect(
      shown(tester),
      'Ana, até este mês ficou R\$ 40,00:\n\n'
      '10/09/2026 · Feira · R\$ 40,00',
    );
    await unmountApp(tester);
  });

  testWidgets('R19.9 quem não deve até este mês não tem Cobrar', (
    tester,
  ) async {
    await entry(
      'Sofá',
      cents: 10000,
      shares: {ana: -10000},
      date: DateTime.utc(2026, 10, 12),
      installment: (2, 3, DateTime.utc(2026, 11)),
    );
    await open(tester);

    expect(find.text('Não vou receber'), findsOneWidget);
    expect(charge, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R19.9 a prévia aberta acompanha os dados e envia o que mostra', (
    tester,
  ) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    await open(tester);
    await tap(tester, charge);
    await payment(1500, DateTime.utc(2026, 10, 2));
    await settle(tester);

    expect(shown(tester), contains('ficou R\$ 25,00'));
    final visible = shown(tester);
    await tap(tester, share);
    expect(sharer.texts, [visible]);
    await unmountApp(tester);
  });

  testWidgets('R19.9 quitou com a prévia aberta: não há o que enviar', (
    tester,
  ) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    await open(tester);
    await tap(tester, charge);
    await payment(4000, DateTime.utc(2026, 10, 2));
    await settle(tester);

    expect(shown(tester), 'Não há nada a cobrar até este mês.');
    expect(share, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R13.5 no modo discreto cobrar pede para desligá-lo', (
    tester,
  ) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    await setDiscreet(on: true);
    await open(tester);
    await tap(tester, charge);

    expect(preview, findsNothing);
    expect(find.text(_discreetNotice), findsOneWidget);

    await tester.tap(find.text('Desligar'));
    await settle(tester);
    expect((await SettingsRepository(db).get()).discreetMode, isFalse);
    expect(sharer.texts, isEmpty);
    await tap(tester, charge);
    expect(shown(tester), contains('R\$ 40,00'));
    await unmountApp(tester);
  });

  testWidgets('R13.5 modo discreto ligado com a prévia aberta esconde tudo', (
    tester,
  ) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    await open(tester);
    await tap(tester, charge);
    await setDiscreet(on: true);
    await settle(tester);

    expect(shown(tester), _discreetNotice);
    expect(find.textContaining('40,00'), findsNothing);
    expect(share, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 falha ao compartilhar avisa na folha e deixa repetir', (
    tester,
  ) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    await open(tester);
    await tap(tester, charge);
    for (final (error, message) in [
      (const TextShareException('Recusado.'), 'Recusado.'),
      (StateError('x'), 'Não consegui compartilhar.'),
    ]) {
      sharer.error = error;
      await tap(tester, share);
      expect(find.text(message), findsOneWidget);
      expect(preview, findsOneWidget);
    }
    sharer.error = null;
    await tap(tester, share);

    expect(sharer.texts, hasLength(3));
    expect(preview, findsNothing);
    await unmountApp(tester);
  });

  testWidgets('T15 dois toques enviam uma vez só', (tester) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    sharer.pending = Completer<void>();
    await open(tester);
    await tap(tester, charge);
    final button = tester.widget<FilledButton>(share);
    button.onPressed!();
    button.onPressed!();
    await tester.pump();

    expect(sharer.texts, hasLength(1));
    expect(tester.widget<FilledButton>(share).onPressed, isNull);
    sharer.pending!.complete();
    await settle(tester);
    await unmountApp(tester);
  });

  testWidgets('T15 fechar a folha durante o envio não fecha a pessoa', (
    tester,
  ) async {
    await purchase('Feira', 4000, DateTime.utc(2026, 9, 10));
    sharer.pending = Completer<void>();
    await open(tester);
    await tap(tester, charge);
    await tester.tap(share);
    await tester.pump();
    Navigator.of(tester.element(preview)).pop();
    await tester.pump(const Duration(milliseconds: 20));
    sharer.pending!.complete();
    await settle(tester);

    expect(preview, findsNothing);
    expect(find.byType(PersonScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmountApp(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('T15 cobrar cabe em 320 dp a ${scale}x', (tester) async {
      for (var i = 1; i <= 20; i++) {
        await purchase('Compra $i', 1000, DateTime.utc(2026, 9, i));
      }
      await open(tester);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320 * 3, 480 * 3);
      await settle(tester);

      expectWholeWords(tester, find.text('Cobrar'), 'Cobrar');
      await tap(tester, charge);
      expectWholeWords(tester, find.text('Compartilhar'), 'Compartilhar');
      expect(share.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(share);
      await settle(tester);
      expect(sharer.texts.single, contains('Compra 20'));
      await unmountApp(tester);
    });
  }
}
