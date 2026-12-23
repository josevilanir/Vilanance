import 'dart:ui' show Tristate;

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/tokens.dart';
import 'package:vilanance/transactions/presentation/lancar/context_pills.dart';

import '../support/app_fonts.dart';

AccountRow _account(
  String id,
  String name, {
  AccountKind kind = AccountKind.wallet,
  Institution institution = Institution.none,
}) => AccountRow(
  id: id,
  name: name,
  institution: institution,
  kind: kind,
  isSystem: kind == AccountKind.wallet,
  archived: false,
  createdAt: DateTime.utc(2026),
);

BoxDecoration _pillDecoration(WidgetTester tester, Finder pill) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: pill, matching: find.byType(DecoratedBox)).first,
  );
  return switch (box.decoration) {
    final BoxDecoration decoration => decoration,
    final other => throw TestFailure('Esperava BoxDecoration, veio $other'),
  };
}

Future<void> _pumpPills(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(412, 800),
  double scale = 1.0,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(brightness),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const <Locale>[Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initDateFormats();
    await loadAppFonts();
  });

  final today = DateTime.utc(2026, 10, 19);
  final yesterday = DateTime.utc(2026, 10, 18);
  final accounts = <AccountRow>[
    _account('wallet', 'Carteira'),
    _account(
      'nubank',
      'Nubank Cartão',
      kind: AccountKind.creditCard,
      institution: Institution.nubank,
    ),
    _account(
      'bb',
      'BB Conta',
      kind: AccountKind.checking,
      institution: Institution.bancoDoBrasil,
    ),
  ];

  testWidgets('exibe conta, data e detalhes num Wrap com altura 36 e alvo 44', (
    tester,
  ) async {
    await _pumpPills(
      tester,
      ContextPills(
        accounts: accounts,
        accountId: 'wallet',
        onAccount: (_) {},
        date: today,
        today: today,
        onDate: (_) {},
        detailsFilled: false,
        onDetails: () {},
      ),
    );

    final wrap = find.byType(Wrap);
    expect(wrap, findsOneWidget);

    for (final key in const <Key>[
      Key('context-pill-account'),
      Key('context-pill-date'),
      Key('context-pill-details'),
    ]) {
      final pill = find.descendant(of: wrap, matching: find.byKey(key));
      expect(pill, findsOneWidget);
      final target = find.descendant(of: pill, matching: find.byType(InkWell));
      expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
      expect(tester.getSize(target).width, greaterThanOrEqualTo(44));
      final visual = find
          .descendant(of: pill, matching: find.byType(DecoratedBox))
          .first;
      expect(tester.getSize(visual).height, closeTo(36, 0.1));
    }

    expect(find.text('Carteira'), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('+ detalhes'), findsOneWidget);
  });

  testWidgets('pílula da conta abre lista de contas e atualiza ao escolher', (
    tester,
  ) async {
    var accountId = 'wallet';
    await _pumpPills(
      tester,
      StatefulBuilder(
        builder: (context, setState) => ContextPills(
          accounts: accounts,
          accountId: accountId,
          onAccount: (id) => setState(() => accountId = id),
          date: today,
          today: today,
          onDate: (_) {},
          detailsFilled: false,
          onDetails: () {},
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('context-pill-account')));
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Conta')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Nubank Cartão')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('BB Conta')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Nubank Cartão')),
    );
    await tester.pumpAndSettle();

    expect(accountId, 'nubank');
    expect(find.text('Nubank Cartão'), findsOneWidget);

    await tester.tap(find.byKey(const Key('context-pill-account')));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(sheet)).pop();
    await tester.pumpAndSettle();

    expect(accountId, 'nubank');
  });

  testWidgets('pílula da data formata Hoje, Ontem e outra data', (
    tester,
  ) async {
    for (final (date, label) in <(DateTime, String)>[
      (today, 'Hoje'),
      (yesterday, 'Ontem'),
      (DateTime.utc(2026, 10, 10), '10/10/2026'),
    ]) {
      await _pumpPills(
        tester,
        ContextPills(
          accounts: accounts,
          accountId: 'wallet',
          onAccount: (_) {},
          date: date,
          today: today,
          onDate: (_) {},
          detailsFilled: false,
          onDetails: () {},
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('context-pill-date')),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('pílula da data permite alternar entre Hoje e Ontem', (
    tester,
  ) async {
    var selectedDate = today;
    await _pumpPills(
      tester,
      StatefulBuilder(
        builder: (context, setState) => ContextPills(
          accounts: accounts,
          accountId: 'wallet',
          onAccount: (_) {},
          date: selectedDate,
          today: today,
          onDate: (next) => setState(() => selectedDate = next),
          detailsFilled: false,
          onDetails: () {},
        ),
      ),
    );

    final datePill = find.byKey(const Key('context-pill-date'));
    await tester.tap(datePill);
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Hoje')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Ontem')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Outro dia')),
      findsOneWidget,
    );

    await tester.tap(find.descendant(of: sheet, matching: find.text('Ontem')));
    await tester.pumpAndSettle();

    expect(selectedDate, yesterday);
    expect(
      find.descendant(of: datePill, matching: find.text('Ontem')),
      findsOneWidget,
    );

    await tester.tap(datePill);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: sheet, matching: find.text('Hoje')));
    await tester.pumpAndSettle();

    expect(selectedDate, today);
    expect(
      find.descendant(of: datePill, matching: find.text('Hoje')),
      findsOneWidget,
    );
  });

  testWidgets(
    'R9.11 Outro dia abre calendário com data futura fora do alcance e permite data passada',
    (tester) async {
      var selectedDate = DateTime.utc(2026, 10, 15);
      await _pumpPills(
        tester,
        StatefulBuilder(
          builder: (context, setState) => ContextPills(
            accounts: accounts,
            accountId: 'wallet',
            onAccount: (_) {},
            date: selectedDate,
            today: today,
            onDate: (next) => setState(() => selectedDate = next),
            detailsFilled: false,
            onDetails: () {},
          ),
        ),
      );

      final datePill = find.byKey(const Key('context-pill-date'));
      Future<void> openCalendar() async {
        await tester.tap(datePill);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Outro dia'),
          ),
        );
        await tester.pumpAndSettle();
      }

      await openCalendar();
      final dialogFinder = find.byType(DatePickerDialog);
      expect(dialogFinder, findsOneWidget);
      final dialog = tester.widget<DatePickerDialog>(dialogFinder);
      expect(dialog.lastDate, DateTime(2026, 10, 19));

      final pickerFinder = find.byType(CalendarDatePicker);
      expect(pickerFinder, findsOneWidget);
      final picker = tester.widget<CalendarDatePicker>(pickerFinder);
      expect(picker.lastDate, DateTime(2026, 10, 19));

      final okLabel = MaterialLocalizations.of(
        tester.element(pickerFinder),
      ).okButtonLabel;
      await tester.tap(
        find.descendant(of: pickerFinder, matching: find.text('20')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(okLabel));
      await tester.pumpAndSettle();

      expect(selectedDate, DateTime.utc(2026, 10, 15));

      await openCalendar();
      await tester.tap(
        find.descendant(of: pickerFinder, matching: find.text('10')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(okLabel));
      await tester.pumpAndSettle();

      expect(selectedDate, DateTime.utc(2026, 10, 10));
      expect(
        find.descendant(of: datePill, matching: find.text('10/10/2026')),
        findsOneWidget,
      );
    },
  );

  testWidgets('pílula + detalhes chama onDetails e destaca quando preenchida', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    var filled = false;
    await _pumpPills(
      tester,
      StatefulBuilder(
        builder: (context, setState) => ContextPills(
          accounts: accounts,
          accountId: 'wallet',
          onAccount: (_) {},
          date: today,
          today: today,
          onDate: (_) {},
          detailsFilled: filled,
          onDetails: () => setState(() {
            taps++;
            filled = true;
          }),
        ),
      ),
    );

    final detailsPill = find.byKey(const Key('context-pill-details'));
    expect(
      _pillDecoration(tester, detailsPill).border,
      Border.all(color: VColors.light.divider),
    );
    expect(
      tester.getSemantics(detailsPill).flagsCollection.isSelected,
      Tristate.isFalse,
    );

    await tester.tap(detailsPill);
    await tester.pumpAndSettle();

    expect(taps, 1);
    expect(
      _pillDecoration(tester, detailsPill).border,
      Border.all(color: VColors.light.primary),
    );
    expect(
      tester.getSemantics(detailsPill).flagsCollection.isSelected,
      Tristate.isTrue,
    );

    handle.dispose();
  });

  testWidgets('R9.11 Hoje e Ontem saem em UTC à meia-noite', (tester) async {
    final picked = <DateTime>[];
    await _pumpPills(
      tester,
      ContextPills(
        accounts: accounts,
        accountId: 'wallet',
        onAccount: (_) {},
        date: DateTime.utc(2026, 10, 10),
        today: DateTime(2026, 10, 19, 23, 30),
        onDate: picked.add,
        onDetails: () {},
      ),
    );

    for (final option in ['Hoje', 'Ontem']) {
      await tester.tap(find.byKey(const Key('context-pill-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
    }

    expect(picked, [today, yesterday]);
  });

  for (final scale in <double>[1.0, 2.0]) {
    testWidgets('cabe em 320 dp a $scale sem overflow', (tester) async {
      await _pumpPills(
        tester,
        ContextPills(
          accounts: <AccountRow>[
            _account(
              'black',
              'Nubank Cartão Black',
              kind: AccountKind.creditCard,
              institution: Institution.nubank,
            ),
          ],
          accountId: 'black',
          onAccount: (_) {},
          date: DateTime.utc(2026, 10, 10),
          today: today,
          onDate: (_) {},
          detailsFilled: true,
          onDetails: () {},
        ),
        size: const Size(320, 640),
        scale: scale,
      );

      for (final key in const <Key>[
        Key('context-pill-account'),
        Key('context-pill-date'),
        Key('context-pill-details'),
      ]) {
        final target = find.descendant(
          of: find.byKey(key),
          matching: find.byType(InkWell),
        );
        expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
        expect(tester.getSize(target).width, greaterThanOrEqualTo(44));
      }
      expect(
        tester
            .renderObject<RenderParagraph>(find.text('Nubank Cartão Black'))
            .didExceedMaxLines,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
