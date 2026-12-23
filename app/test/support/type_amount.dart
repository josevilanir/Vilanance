import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/transactions/presentation/lancar/amount_display.dart';

Future<void> typeAmount(WidgetTester tester, String digits) async {
  final display = tester.widget<AmountDisplay>(find.byType(AmountDisplay));
  if (display.cents != 0) {
    await tester.longPress(find.byKey(const Key('amount-key-backspace')));
    await tester.pump();
  }
  for (final digit in digits.split('')) {
    await tester.tap(find.byKey(Key('amount-key-$digit')));
    await tester.pump();
  }
}
