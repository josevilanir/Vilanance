import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/transactions/presentation/undo_snack_bar.dart';

void main() {
  late GlobalKey<ScaffoldMessengerState> messenger;

  Future<void> pumpHost(WidgetTester tester) async {
    messenger = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(scaffoldMessengerKey: messenger, home: const Scaffold()),
    );
  }

  Future<void> show(
    WidgetTester tester, {
    String message = 'Excluído',
    Future<void> Function()? action,
  }) async {
    showUndoSnackBar(
      messenger.currentState!,
      message: message,
      actionLabel: 'Desfazer',
      action: action ?? () async {},
    );
    await tester.pumpAndSettle();
  }

  testWidgets('R9.13 o aviso some depois de 5 s', (tester) async {
    await pumpHost(tester);
    await show(tester);

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Excluído'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Excluído'), findsNothing);
  });

  testWidgets('R9.13 o aviso novo troca o anterior', (tester) async {
    await pumpHost(tester);
    await show(tester, message: 'primeiro');
    await show(tester, message: 'segundo');
    await show(tester, message: 'terceiro');

    expect(find.text('terceiro'), findsOneWidget);
    expect(find.text('primeiro'), findsNothing);
    expect(find.text('segundo'), findsNothing);
  });

  testWidgets('R9.13 "Desfazer" roda a ação uma vez', (tester) async {
    var runs = 0;
    await pumpHost(tester);
    await show(tester, action: () async => runs++);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(runs, 1);
    expect(find.text(undoFailedMessage), findsNothing);
  });

  testWidgets('R9.13 falha avisa sem texto técnico e registra', (tester) async {
    final logs = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
    addTearDown(() => debugPrint = original);
    await pumpHost(tester);
    await show(tester, action: () async => throw StateError('segredo'));

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    debugPrint = original;

    expect(find.text(undoFailedMessage), findsOneWidget);
    expect(find.textContaining('segredo'), findsNothing);
    expect(tester.takeException(), isNull);
    expect(logs.single, startsWith('Falha na ação do aviso: StateError\n'));
    expect(logs.single, isNot(contains('segredo')));
  });
}
