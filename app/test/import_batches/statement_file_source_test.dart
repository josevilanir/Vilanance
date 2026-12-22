import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/import_batches/data/statement_file.dart';
import 'package:vilanance/import_batches/data/statement_file_source.dart';

const channel = MethodChannel('vilanance/statement_files');
const technical = 'java.io.FileNotFoundException: /data/user/0/extrato.csv';
const generic = 'Algo deu errado com o arquivo';
const unreadable = 'Não foi possível ler o arquivo';

const phrases = {
  'too_large': 'Arquivo maior que 5 MB',
  'unreadable': unreadable,
  'busy': 'Já há uma escolha de arquivo aberta',
  'unavailable': 'Não foi possível abrir o seletor de arquivos',
  'IllegalStateException': generic,
};

final malformed = <String, Object>{
  'sem bytes': {'name': 'a.csv'},
  'sem nome': {'bytes': Uint8List(1)},
  'bytes de outro tipo': {'name': 'a.csv', 'bytes': 'texto'},
  'no lugar do mapa, um texto': 'texto',
};

Matcher failsWith(String message) => throwsA(
  isA<StatementFileException>().having((e) => e.message, 'message', message),
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  late PlatformStatementFileSource source;
  late List<Object> errors;
  late List<StatementFile> received;

  setUp(() {
    source = PlatformStatementFileSource();
    errors = [];
    received = [];
    source.shared.listen(received.add, onError: errors.add);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    source.dispose();
  });

  void answer(Future<Object?> Function() reply) =>
      messenger.setMockMethodCallHandler(channel, (_) => reply());

  Future<void> send(String method, Object? arguments) async {
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall(method, arguments),
      ),
      (_) {},
    );
    await pumpEventQueue();
  }

  final calls = {
    'pick': () => source.pick(),
    'takeShared': () => source.takeShared(),
  };

  for (final MapEntry(key: method, value: call) in calls.entries) {
    group(method, () {
      for (final MapEntry(key: code, value: phrase) in phrases.entries) {
        test('o código $code vira frase do app', () async {
          answer(
            () async => throw PlatformException(code: code, message: technical),
          );
          await expectLater(call(), failsWith(phrase));
        });
      }

      for (final MapEntry(key: name, value: reply) in malformed.entries) {
        test('resposta malformada ($name) vira erro de arquivo', () async {
          answer(() async => reply);
          await expectLater(call(), failsWith(unreadable));
        });
      }

      test('entrega o arquivo bem formado', () async {
        answer(
          () async => {
            'name': 'a.csv',
            'bytes': Uint8List.fromList([1, 2]),
          },
        );
        final file = await call();
        expect(file!.name, 'a.csv');
        expect(file.bytes, [1, 2]);
      });
    });
  }

  for (final MapEntry(key: code, value: phrase) in phrases.entries) {
    test('sharedError com o código $code vira frase do app', () async {
      await send('sharedError', {'code': code, 'message': technical});
      expect(errors.single.toString(), phrase);
    });
  }

  test('sharedError malformado vira a frase genérica', () async {
    await send('sharedError', 'texto');
    expect(errors.single.toString(), generic);
  });

  for (final MapEntry(key: name, value: arguments) in malformed.entries) {
    test('shared malformado ($name) vira erro de arquivo', () async {
      await send('shared', arguments);
      expect(errors.single.toString(), unreadable);
      expect(received, isEmpty);
    });
  }
}
