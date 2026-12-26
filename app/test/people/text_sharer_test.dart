import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/people/data/text_sharer.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('vilanance/text_share');
  const sharer = PlatformTextSharer();

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Matcher refusal(String message) => throwsA(
    isA<TextShareException>().having((e) => e.message, 'message', message),
  );

  test('R19.9 entrega ao aparelho só o texto', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });

    await sharer.share('Ana, até este mês ficou R\$ 40,00');

    expect(calls.single.method, 'share');
    expect(calls.single.arguments, {
      'text': 'Ana, até este mês ficou R\$ 40,00',
    });
  });

  test('R19.9 cada recusa do aparelho vira uma mensagem', () async {
    for (final (code, message) in [
      ('busy', 'O compartilhar já está aberto.'),
      ('unavailable', 'Não consegui abrir o compartilhar.'),
    ]) {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: code),
      );
      await expectLater(sharer.share('x'), refusal(message));
    }
  });

  test('R19.9 aparelho sem o canal também avisa', () async {
    await expectLater(
      sharer.share('x'),
      refusal('Não consegui abrir o compartilhar.'),
    );
  });
}
