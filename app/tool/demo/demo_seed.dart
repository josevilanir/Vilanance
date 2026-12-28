import 'dart:convert';
import 'dart:math';

import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vilanance/budgets/application/tracking_service.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/data_wipe.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/import_batches/application/batch_confirmation_service.dart';
import 'package:vilanance/import_batches/application/batch_reading_service.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/application/receive_service.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/investments/application/investment_goal_service.dart';
import 'package:vilanance/onboarding/application/onboarding_service.dart';
import 'package:vilanance/people/application/people_service.dart';
import 'package:vilanance/settings/application/settings_service.dart';
import 'package:vilanance/transactions/application/manual_entry_service.dart';
import 'package:vilanance/transactions/application/transactions_service.dart';

import 'demo_data.dart';

const _monthCount = 3;
const _daysUntilStatement = 3;

const _accountChoices = {
  DemoAccount.card: AccountChoice(
    'Nubank Cartão',
    Institution.nubank,
    AccountKind.creditCard,
    closingDay: 25,
    dueDay: 5,
  ),
  DemoAccount.checking: AccountChoice(
    'Nubank Conta',
    Institution.nubank,
    AccountKind.checking,
  ),
  DemoAccount.bb: AccountChoice(
    'BB Corrente',
    Institution.bancoDoBrasil,
    AccountKind.checking,
  ),
};

typedef _Line = ({DateTime date, int cents, String text});

Future<void> seedDemoData(
  AppDatabase db, {
  required DateTime today,
  bool reset = false,
}) => db.transaction(() async {
  if (reset) await wipeAllData(db);
  final day = DateTime.utc(today.year, today.month, today.day, 12);
  var now = day;
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(() => now),
    ],
  );
  try {
    final settings = await container.read(settingsRepositoryProvider).get();
    if (settings.onboardingDone) return;
    await _DemoSeed(container, today: day, setClock: (d) => now = d).run();
  } finally {
    container.dispose();
  }
});

class _DemoSeed {
  _DemoSeed(this._container, {required this.today, required this.setClock});

  final ProviderContainer _container;
  final DateTime today;
  final void Function(DateTime) setClock;

  late final Map<DemoAccount, String> _accounts;
  late final Map<SystemCategory, String> _categories;

  DateTime _date(int month, int day) {
    final first = DateTime.utc(
      today.year,
      today.month - _monthCount + 1 + month,
    );
    final lastDay = DateTime.utc(first.year, first.month + 1, 0).day;
    return DateTime.utc(first.year, first.month, min(day, lastDay), 12);
  }

  Future<void> run() async {
    setClock(_date(0, 1));
    await _setUp();
    var billCents = demoFirstBillCents;
    for (var month = 0; month < _monthCount - 1; month++) {
      billCents = await _closedMonth(month, billCents);
    }
    await _currentMonth(_monthCount - 1);
  }

  Future<void> _setUp() async {
    await _container
        .read(onboardingServiceProvider)
        .complete(OnboardingDraft(accounts: _accountChoices.values.toList()));
    final accounts = await _container.read(accountsRepositoryProvider).active();
    _accounts = {
      for (final MapEntry(:key, :value) in _accountChoices.entries)
        key: accounts.firstWhere((a) => a.name == value.name).id,
      DemoAccount.wallet: accounts
          .firstWhere((a) => a.kind == AccountKind.wallet)
          .id,
    };
    _categories = await _container
        .read(categoriesRepositoryProvider)
        .systemIds();
    await _setBudgets();
    await _addRules();
    await _container
        .read(settingsServiceProvider)
        .setReferenceIncome(demoReferenceIncomeCents);
    await _container
        .read(investmentGoalServiceProvider)
        .setGoal(demoInvestmentGoalCents);
  }

  Future<void> _setBudgets() async {
    final tracking = _container.read(trackingServiceProvider);
    for (final MapEntry(:key, :value) in demoBudgets.entries) {
      await tracking.setTracked(_categories[key]!, tracked: true);
      await tracking.setBudget(_categories[key]!, BudgetTarget.fixed(value));
    }
  }

  Future<void> _addRules() async {
    final transactions = _container.read(transactionsServiceProvider);
    for (final entry in demoEntries.where((e) => e.ruled)) {
      await transactions.addRule(
        RuleProposal(
          pattern: entry.bankText,
          matchType: RuleMatchType.contains,
          origin: RuleOrigin.user,
          cleanName: entry.name,
          categoryId: _categories[entry.category],
        ),
      );
    }
  }

  Iterable<DemoEntry> _entriesOf(int month) =>
      demoEntries.where((e) => e.singleMonth == null || e.singleMonth == month);

  Future<int> _closedMonth(int month, int billCents) async {
    for (final entry in _entriesOf(month)) {
      if (!entry.launched && entry.account != DemoAccount.wallet) continue;
      await _launch(
        entry,
        month,
        entry.centsIn(month) + entry.launchedDifferenceCents,
      );
    }
    if (month == 0) await _launchInstallments();

    final card = _linesOf(DemoAccount.card, month);
    final chargedCents = -card.fold(0, (sum, l) => sum + l.cents);
    final billDate = _date(month, demoBillDay);
    card.add((date: billDate, cents: billCents, text: 'Pagamento recebido'));
    final checking = _linesOf(DemoAccount.checking, month)
      ..add((date: billDate, cents: -billCents, text: 'Pagamento de fatura'));

    final label = _isoDate(_date(month, 1)).substring(0, 7);
    final lastDay = _date(month, 31);
    final received = lastDay.add(const Duration(days: _daysUntilStatement));
    setClock(received.isAfter(today) ? today : received);
    await _receive(_cardCsv('nubank_fatura_$label.csv', card), isCard: true);
    await _receive(_checkingCsv('nubank_conta_$label.csv', checking));
    await _receive(
      _bbOfx(
        'bb_corrente_$label.ofx',
        _linesOf(DemoAccount.bb, month),
        start: _date(month, 1),
        end: lastDay,
      ),
    );
    return chargedCents;
  }

  List<_Line> _linesOf(DemoAccount account, int month) => [
    for (final e in _entriesOf(month))
      if (e.account == account)
        (date: _date(month, e.day), cents: e.centsIn(month), text: e.bankText),
    if (account == DemoAccount.card)
      (
        date: _date(0, demoInstallmentDay),
        cents: -(demoInstallmentTotalCents ~/ demoInstallmentCount),
        text:
            '$demoInstallmentBankText - Parcela '
            '${month + 1}/$demoInstallmentCount',
      ),
  ];

  Future<void> _currentMonth(int month) async {
    for (final entry in _entriesOf(month)) {
      if (_date(month, entry.day).isAfter(today)) continue;
      await _launch(entry, month, entry.centsIn(month));
    }
    await _splitWithFriends(month);
  }

  Future<Set<String>> _launch(DemoEntry entry, int month, int cents) => _save(
    _date(month, entry.day),
    ManualEntryDraft(
      amountCents: cents.abs(),
      categoryId: _categories[entry.category],
      accountId: _accounts[entry.account]!,
      date: _date(month, entry.day),
      description: entry.name,
      income: cents > 0,
    ),
  );

  Future<void> _launchInstallments() async {
    final date = _date(0, demoInstallmentDay);
    await _save(
      date,
      ManualEntryDraft(
        amountCents: demoInstallmentTotalCents,
        categoryId: _categories[SystemCategory.shopping],
        accountId: _accounts[DemoAccount.card]!,
        date: date,
        description: demoInstallmentName,
        installments: demoInstallmentCount,
      ),
    );
  }

  Future<void> _splitWithFriends(int month) async {
    final date = _date(month, 1);
    final people = _container.read(peopleServiceProvider);
    final friends = [
      for (final name in demoFriends) await people.createPerson(name),
    ];
    await _save(
      date,
      ManualEntryDraft(
        amountCents: demoSplitCents,
        categoryId: _categories[SystemCategory.restaurants],
        accountId: _accounts[DemoAccount.card]!,
        date: date,
        description: demoSplitName,
        shares: [
          for (final friend in friends)
            PersonShare(friend.id, demoFriendShareCents),
        ],
      ),
    );
    final payment = await _save(
      date,
      ManualEntryDraft(
        amountCents: demoFriendShareCents,
        categoryId: _categories[SystemCategory.reimbursements],
        accountId: _accounts[DemoAccount.checking]!,
        date: date,
        description: 'Pix de ${friends.first.name}',
        income: true,
      ),
    );
    await people.linkPayment(payment.single, friends.first.id);
  }

  Future<Set<String>> _save(DateTime date, ManualEntryDraft draft) async {
    setClock(date);
    final result = await _container
        .read(manualEntryServiceProvider)
        .save(draft);
    return switch (result) {
      ManualEntrySaved(:final ids) => ids,
      ManualEntryRejected(:final errors) => throw StateError(
        'Lançamento de exemplo recusado: ${draft.description} $errors',
      ),
    };
  }

  Future<void> _receive(StatementFile file, {bool isCard = false}) async {
    final outcome = await _container.read(receiveServiceProvider).start(file);
    if (outcome is! ReceiveStarted) {
      throw StateError('${file.name} não entrou: ${outcome.runtimeType}');
    }
    final id = outcome.batchId;
    await _container
        .read(batchReconciliationServiceProvider)
        .ensureReconciled(id);
    if (isCard) {
      final reading = _container.read(batchReadingServiceProvider);
      final read = await reading.reading(id);
      await reading.setPrintedTotal(id, read.readTotalCents);
    }
    await _container.read(batchConfirmationServiceProvider).confirm(id);
  }
}

String _isoDate(DateTime d) => d.toIso8601String().substring(0, 10);

String _decimal(int cents) => (cents / 100).toStringAsFixed(2);

StatementFile _cardCsv(String name, List<_Line> lines) => StatementFile(
  name,
  utf8.encode(
    [
      'date,title,amount',
      for (final l in lines)
        '${_isoDate(l.date)},${l.text},${_decimal(-l.cents)}',
    ].join('\n'),
  ),
);

StatementFile _checkingCsv(String name, List<_Line> lines) => StatementFile(
  name,
  utf8.encode(
    [
      'Data,Valor,Identificador,Descrição',
      for (final (i, l) in lines.indexed)
        '${_isoDate(l.date).split('-').reversed.join('/')},'
            '${_decimal(l.cents)},$name-$i,${l.text}',
    ].join('\n'),
  ),
);

StatementFile _bbOfx(
  String name,
  List<_Line> lines, {
  required DateTime start,
  required DateTime end,
}) {
  String ofxDate(DateTime d) => _isoDate(d).replaceAll('-', '');
  return StatementFile(
    name,
    latin1.encode(
      [
        'OFXHEADER:100',
        'DATA:OFXSGML',
        'VERSION:102',
        'ENCODING:USASCII',
        'CHARSET:1252',
        '',
        '<OFX>',
        '<FI>',
        '<ORG>Banco do Brasil',
        '<FID>1',
        '</FI>',
        '<BANKMSGSRSV1>',
        '<STMTRS>',
        '<CURDEF>BRL',
        '<BANKACCTFROM>',
        '<BANKID>001',
        '<ACCTID>00000-0',
        '<ACCTTYPE>CHECKING',
        '</BANKACCTFROM>',
        '<BANKTRANLIST>',
        '<DTSTART>${ofxDate(start)}',
        '<DTEND>${ofxDate(end)}',
        for (final (i, l) in lines.indexed) ...[
          '<STMTTRN>',
          '<TRNTYPE>OTHER',
          '<DTPOSTED>${ofxDate(l.date)}',
          '<TRNAMT>${_decimal(l.cents)}',
          '<FITID>${ofxDate(start)}-$i',
          '<NAME>${l.text}',
          '</STMTTRN>',
        ],
        '</BANKTRANLIST>',
        '</STMTRS>',
        '</BANKMSGSRSV1>',
        '</OFX>',
      ].join('\n'),
    ),
  );
}
