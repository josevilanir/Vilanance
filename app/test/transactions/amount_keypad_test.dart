import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/theme/app_theme.dart';
import 'package:vilanance/theme/tokens.dart';
import 'package:vilanance/transactions/presentation/lancar/amount_display.dart';
import 'package:vilanance/transactions/presentation/lancar/amount_keypad.dart';

class _KeypadHarness extends StatefulWidget {
  const _KeypadHarness({
    required this.initialCents,
    required this.onSave,
    required this.onSaveAndNew,
    super.key,
    this.errorText,
  });

  final int initialCents;
  final VoidCallback onSave;
  final VoidCallback onSaveAndNew;
  final String? errorText;

  @override
  State<_KeypadHarness> createState() => _KeypadHarnessState();
}

class _KeypadHarnessState extends State<_KeypadHarness> {
  late int _cents = widget.initialCents;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmountDisplay(cents: _cents, errorText: widget.errorText),
      AmountKeypad(
        cents: _cents,
        onChanged: (next) => setState(() => _cents = next),
        onSave: widget.onSave,
        onSaveAndNew: widget.onSaveAndNew,
      ),
    ],
  );
}

List<Object?> _captureHaptics(WidgetTester tester) {
  final calls = <Object?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') {
      calls.add(call.arguments);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return calls;
}

Future<void> _pumpWidget(
  WidgetTester tester,
  Widget child, {
  double width = 360,
  double height = 800,
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(brightness),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: app!,
      ),
      home: Scaffold(body: child),
    ),
  );
}

const _allTargetKeys = [
  'amount-key-1',
  'amount-key-2',
  'amount-key-3',
  'amount-key-4',
  'amount-key-5',
  'amount-key-6',
  'amount-key-7',
  'amount-key-8',
  'amount-key-9',
  'amount-key-00',
  'amount-key-0',
  'amount-key-backspace',
  'lancar-save-and-new',
  'lancar-save',
];

void main() {
  testWidgets(
    'R9.12 toque em cada dígito de 1 a 9 e 0 compõe o valor na ordem das linhas',
    (tester) async {
      await _pumpWidget(
        tester,
        _KeypadHarness(initialCents: 0, onSave: () {}, onSaveAndNew: () {}),
      );

      const rows = [
        ['amount-key-1', 'amount-key-2', 'amount-key-3'],
        ['amount-key-4', 'amount-key-5', 'amount-key-6'],
        ['amount-key-7', 'amount-key-8', 'amount-key-9'],
        ['amount-key-00', 'amount-key-0', 'amount-key-backspace'],
      ];
      double? previousBottom;
      for (final row in rows) {
        final rects = [
          for (final id in row) tester.getRect(find.byKey(Key(id))),
        ];
        expect(rects[1].top, closeTo(rects[0].top, 0.5));
        expect(rects[2].top, closeTo(rects[0].top, 0.5));
        expect(rects[0].left, lessThan(rects[1].left));
        expect(rects[1].left, lessThan(rects[2].left));
        if (previousBottom != null) {
          expect(rects[0].top, greaterThan(previousBottom));
        }
        previousBottom = rects[0].bottom;
      }
      expect(
        tester.getRect(find.byKey(const Key('lancar-save-and-new'))).top,
        greaterThan(previousBottom!),
      );
      expect(
        tester.getRect(find.byKey(const Key('lancar-save'))).top,
        greaterThan(previousBottom),
      );

      const expected = <(int, String)>[
        (1, r'R$ 0,01'),
        (2, r'R$ 0,12'),
        (3, r'R$ 1,23'),
        (4, r'R$ 12,34'),
        (5, r'R$ 123,45'),
        (6, r'R$ 1.234,56'),
        (7, r'R$ 12.345,67'),
        (8, r'R$ 123.456,78'),
        (9, r'R$ 1.234.567,89'),
        (0, r'R$ 12.345.678,90'),
      ];
      for (final (digit, formatted) in expected) {
        await tester.tap(find.byKey(Key('amount-key-$digit')));
        await tester.pump();
        expect(find.text(formatted), findsOneWidget);
      }
    },
  );

  testWidgets(
    'R9.12 tecla 00 acrescenta dois zeros e respeita o limite de 11 dígitos',
    (tester) async {
      await _pumpWidget(
        tester,
        _KeypadHarness(initialCents: 0, onSave: () {}, onSaveAndNew: () {}),
      );

      await tester.tap(find.byKey(const Key('amount-key-00')));
      await tester.pump();
      expect(find.text(r'R$ 0,00'), findsOneWidget);

      await tester.tap(find.byKey(const Key('amount-key-4')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('amount-key-2')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('amount-key-00')));
      await tester.pump();
      expect(find.text(r'R$ 42,00'), findsOneWidget);

      await _pumpWidget(
        tester,
        _KeypadHarness(
          key: const ValueKey('limit'),
          initialCents: 1234567890,
          onSave: () {},
          onSaveAndNew: () {},
        ),
      );
      await tester.tap(find.byKey(const Key('amount-key-00')));
      await tester.pump();
      expect(find.text(r'R$ 123.456.789,00'), findsOneWidget);

      await tester.tap(find.byKey(const Key('amount-key-5')));
      await tester.pump();
      expect(find.text(r'R$ 123.456.789,00'), findsOneWidget);
    },
  );

  testWidgets('R9.12 dois toques antes do próximo quadro não perdem dígito', (
    tester,
  ) async {
    await _pumpWidget(
      tester,
      _KeypadHarness(initialCents: 0, onSave: () {}, onSaveAndNew: () {}),
    );

    await tester.tap(find.byKey(const Key('amount-key-4')));
    await tester.tap(find.byKey(const Key('amount-key-2')));
    await tester.pump();

    expect(find.text(r'R$ 0,42'), findsOneWidget);
  });

  testWidgets('R9.12 apagar remove um dígito e segurar apagar limpa tudo', (
    tester,
  ) async {
    await _pumpWidget(
      tester,
      _KeypadHarness(initialCents: 4290, onSave: () {}, onSaveAndNew: () {}),
    );
    final backspace = find.byKey(const Key('amount-key-backspace'));

    await tester.tap(backspace);
    await tester.pump();
    expect(find.text(r'R$ 4,29'), findsOneWidget);

    await tester.tap(backspace);
    await tester.pump();
    expect(find.text(r'R$ 0,42'), findsOneWidget);

    await tester.longPress(backspace);
    await tester.pump();
    expect(find.text(r'R$ 0,00'), findsOneWidget);

    await tester.tap(backspace);
    await tester.pump();
    expect(find.text(r'R$ 0,00'), findsOneWidget);
  });

  testWidgets('T06 ações Salvar e Salvar e outro disparam seus callbacks', (
    tester,
  ) async {
    var saved = 0;
    var savedAndNew = 0;
    await _pumpWidget(
      tester,
      AmountKeypad(
        cents: 4290,
        onChanged: (_) {},
        onSave: () => saved++,
        onSaveAndNew: () => savedAndNew++,
      ),
    );

    final saveAndNew = find.byKey(const Key('lancar-save-and-new'));
    final save = find.byKey(const Key('lancar-save'));
    expect(tester.widget<TextButton>(saveAndNew), isA<TextButton>());
    expect(tester.widget<FilledButton>(save), isA<FilledButton>());
    expect(
      find.descendant(of: saveAndNew, matching: find.text('Salvar e outro')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: save, matching: find.text('Salvar')),
      findsOneWidget,
    );

    await tester.tap(saveAndNew);
    await tester.pump();
    await tester.tap(save);
    await tester.pump();

    expect(savedAndNew, 1);
    expect(saved, 1);
  });

  testWidgets('R9.12 cada tecla dispara vibração selectionClick', (
    tester,
  ) async {
    final haptics = _captureHaptics(tester);
    await _pumpWidget(
      tester,
      _KeypadHarness(initialCents: 123, onSave: () {}, onSaveAndNew: () {}),
    );

    for (var digit = 0; digit <= 9; digit++) {
      await tester.tap(find.byKey(Key('amount-key-$digit')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('amount-key-00')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('amount-key-backspace')));
    await tester.pump();
    await tester.longPress(find.byKey(const Key('amount-key-backspace')));
    await tester.pump();

    expect(haptics, List.filled(13, 'HapticFeedbackType.selectionClick'));
  });

  testWidgets('T06 rótulos de acessibilidade no visor e em todas as teclas', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await _pumpWidget(
      tester,
      _KeypadHarness(
        initialCents: 4290,
        errorText: 'Informe o valor',
        onSave: () {},
        onSaveAndNew: () {},
      ),
    );

    expect(find.bySemanticsLabel(r'Valor, R$ 42,90'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('lancar-amount'))).label,
      r'Valor, R$ 42,90',
    );
    expect(
      tester.getSemantics(find.byKey(const Key('lancar-amount'))),
      isSemantics(isLiveRegion: true),
    );
    expect(
      tester.getSemantics(find.text('Informe o valor')),
      isSemantics(label: 'Informe o valor', isLiveRegion: true),
    );

    for (var digit = 0; digit <= 9; digit++) {
      final node = tester.getSemantics(find.byKey(Key('amount-key-$digit')));
      expect(node.label, '$digit');
      expect(node, isSemantics(isButton: true, hasTapAction: true));
    }

    final doubleZero = tester.getSemantics(
      find.byKey(const Key('amount-key-00')),
    );
    expect(doubleZero.label, 'Dois zeros');
    expect(doubleZero, isSemantics(isButton: true, hasTapAction: true));
    expect(find.bySemanticsLabel('Dois zeros'), findsOneWidget);

    final backspace = tester.getSemantics(
      find.byKey(const Key('amount-key-backspace')),
    );
    expect(backspace.label, 'Apagar');
    expect(
      backspace,
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasLongPressAction: true,
        onLongPressHint: 'Limpar valor',
      ),
    );
    expect(find.bySemanticsLabel('Apagar'), findsOneWidget);

    expect(find.bySemanticsLabel('Salvar e outro'), findsOneWidget);
    expect(find.bySemanticsLabel('Salvar'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
    'T06 fonte das teclas respeita escala até 1,3 e trava acima disso',
    (tester) async {
      Future<double> pumpAndMeasure(double scale) async {
        await _pumpWidget(
          tester,
          AmountKeypad(
            cents: 0,
            onChanged: (_) {},
            onSave: () {},
            onSaveAndNew: () {},
          ),
          textScale: scale,
        );
        return tester.getSize(find.text('1')).height;
      }

      final at100 = await pumpAndMeasure(1.0);
      final at130 = await pumpAndMeasure(1.3);
      final at200 = await pumpAndMeasure(2.0);

      expect(at130, greaterThan(at100));
      expect(at200, closeTo(at130, 0.01));
      expect(
        MediaQuery.textScalerOf(tester.element(find.text('1'))).scale(10),
        closeTo(13, 0.01),
      );
      expect(
        MediaQuery.textScalerOf(tester.element(find.text('00'))).scale(10),
        closeTo(13, 0.01),
      );
    },
  );

  const modes = <String, (Brightness, VColors)>{
    'claro': (Brightness.light, VColors.light),
    'escuro': (Brightness.dark, VColors.dark),
  };

  for (final MapEntry(key: mode, value: (brightness, c)) in modes.entries) {
    testWidgets(
      'T06 visor mostra zero em outline, valor em text, centralizado e erro embaixo ($mode)',
      (tester) async {
        await _pumpWidget(
          tester,
          const AmountDisplay(cents: 0, errorText: 'Informe o valor'),
          width: 320,
          brightness: brightness,
        );

        final zeroText = tester.widget<Text>(find.text(r'R$ 0,00'));
        final zeroSpans = (zeroText.textSpan! as TextSpan).children!
            .cast<TextSpan>()
            .toList();
        expect(zeroSpans[0].text, r'R$ ');
        expect(zeroSpans[0].style!.color, c.textVariant);
        expect(zeroSpans[1].text, '0,00');
        expect(zeroSpans[1].style!.color, c.outline);

        final amountRect = tester.getRect(
          find.byKey(const Key('lancar-amount')),
        );
        final errorRect = tester.getRect(find.text('Informe o valor'));
        expect(errorRect.top, greaterThanOrEqualTo(amountRect.bottom));
        expect(
          tester.widget<Text>(find.text('Informe o valor')).style!.color,
          c.danger,
        );

        await _pumpWidget(
          tester,
          const AmountDisplay(cents: 4290),
          width: 320,
          brightness: brightness,
        );

        final valueText = tester.widget<Text>(find.text(r'R$ 42,90'));
        final valueSpans = (valueText.textSpan! as TextSpan).children!
            .cast<TextSpan>()
            .toList();
        expect(valueSpans[0].style!.color, c.textVariant);
        expect(valueSpans[1].text, '42,90');
        expect(valueSpans[1].style!.color, c.text);
        expect(
          tester.getRect(find.text(r'R$ 42,90')).center.dx,
          closeTo(160, 0.5),
        );
        expect(find.text('Informe o valor'), findsNothing);
      },
    );
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'R9.12 alvos de 48 dp e 11 dígitos inteiros visíveis em 320 dp a ${(scale * 100).round()}%',
      (tester) async {
        await _pumpWidget(
          tester,
          _KeypadHarness(
            initialCents: 99999999999,
            errorText: 'Informe o valor',
            onSave: () {},
            onSaveAndNew: () {},
          ),
          width: 320,
          textScale: scale,
        );

        expect(tester.takeException(), isNull);

        final valueFinder = find.text(r'R$ 999.999.999,99');
        expect(valueFinder, findsOneWidget);
        final valueWidget = tester.widget<Text>(valueFinder);
        expect(valueWidget.maxLines, 1);
        expect(valueWidget.softWrap, isFalse);
        expect(valueWidget.overflow, isNot(TextOverflow.ellipsis));

        final bounds = tester.getRect(find.byKey(const Key('lancar-amount')));
        final valueRect = tester.getRect(valueFinder);
        expect(valueRect.left, greaterThanOrEqualTo(bounds.left - 0.5));
        expect(valueRect.right, lessThanOrEqualTo(bounds.right + 0.5));
        expect(valueRect.width, greaterThanOrEqualTo(250));
        expect(valueRect.height, greaterThan(15));

        final errorRect = tester.getRect(find.text('Informe o valor'));
        expect(errorRect.left, greaterThanOrEqualTo(0));
        expect(errorRect.right, lessThanOrEqualTo(320));
        expect(errorRect.top, greaterThanOrEqualTo(bounds.bottom));

        final save = tester.getRect(find.byKey(const Key('lancar-save')));
        final another = tester.getRect(
          find.byKey(const Key('lancar-save-and-new')),
        );
        if (scale == 1.0) {
          expect(save.top, closeTo(another.top, 0.5));
        } else {
          expect(save.top, greaterThanOrEqualTo(another.bottom));
        }

        for (final id in _allTargetKeys) {
          final target = find.byKey(Key(id));
          final size = tester.getSize(target);
          final rect = tester.getRect(target);
          expect(size.width, greaterThanOrEqualTo(48), reason: id);
          expect(size.height, greaterThanOrEqualTo(48), reason: id);
          expect(rect.left, greaterThanOrEqualTo(0), reason: id);
          expect(rect.right, lessThanOrEqualTo(320), reason: id);
        }
      },
    );
  }
}
