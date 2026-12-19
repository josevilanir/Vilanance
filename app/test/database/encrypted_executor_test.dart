import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:vilanance/database/encrypted_executor.dart';

const _key = '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
const _otherKey =
    'ffeeddccbbaa99887766554433221100ffeeddccbbaa99887766554433221100';
const _plainHeader = 'SQLite format 3';
const _keyName = 'vilanance.db.key';
const _storageChannel = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

class _Call {
  _Call(this.method, this.options);

  final String method;
  final Map<Object?, Object?> options;
}

class _FakeKeychain {
  _FakeKeychain([
    Map<String, String> initial = const {},
    this.losesWrites = false,
  ]) : values = {...initial};

  final bool losesWrites;
  final Map<String, String> values;
  final List<_Call> calls = [];

  Future<Object?> handle(MethodCall call) async {
    final args = call.arguments as Map<Object?, Object?>;
    calls.add(_Call(call.method, args['options'] as Map<Object?, Object?>));
    switch (call.method) {
      case 'read':
        return values[args['key']];
      case 'write':
        if (losesWrites) return 'Data has been reset';
        values[args['key'] as String] = args['value'] as String;
        return null;
      default:
        throw UnimplementedError(call.method);
    }
  }

  Iterable<_Call> get writes => calls.where((c) => c.method == 'write');
}

_FakeKeychain _installKeychain([
  Map<String, String> initial = const {},
  bool losesWrites = false,
]) {
  final keychain = _FakeKeychain(initial, losesWrites);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_storageChannel, keychain.handle);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_storageChannel, null),
  );
  return keychain;
}

Database _open(File file, String key) {
  final db = sqlite3.open(file.path);
  try {
    configureCipher(db, key);
  } catch (_) {
    db.close();
    rethrow;
  }
  return db;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('vilanance_cipher_');
    file = File(p.join(dir.path, 'vilanance.db'));
  });

  tearDown(() {
    if (file.existsSync()) file.deleteSync();
    dir.deleteSync();
  });

  void writeSecret() {
    final db = _open(file, _key);
    db.execute('CREATE TABLE secrets (value TEXT NOT NULL)');
    db.execute("INSERT INTO secrets (value) VALUES ('segredo')");
    db.close();
  }

  test('R13.4 o arquivo gravado não começa com o cabeçalho do SQLite', () {
    writeSecret();

    final header = file.openSync()..setPositionSync(0);
    final bytes = header.readSync(_plainHeader.length);
    header.closeSync();

    expect(String.fromCharCodes(bytes), isNot(_plainHeader));
  });

  test('R13.4 reabre e lê o banco com a mesma chave', () {
    writeSecret();

    final db = _open(file, _key);
    final rows = db.select('SELECT value FROM secrets');
    db.close();

    expect(rows.single['value'], 'segredo');
  });

  test('R13.4 chave errada é recusada', () {
    writeSecret();

    final db = _open(file, _otherKey);
    addTearDown(db.close);

    expect(
      () => db.select('SELECT value FROM secrets'),
      throwsA(isA<SqliteException>()),
    );
  });

  group('chave do banco', () {
    const bytes = [1, 2, 3, 4, 5];

    test(
      'R13.4 sem chave e com banco no disco, recusa em vez de gerar outra',
      () async {
        file.writeAsBytesSync(bytes);
        final keychain = _installKeychain();

        await expectLater(
          loadOrCreateKey(storage: keyStorage, directory: dir),
          throwsA(isA<EncryptionKeyMissingException>()),
        );

        expect(keychain.writes, isEmpty);
        expect(keychain.values, isEmpty);
        expect(file.readAsBytesSync(), bytes);
      },
    );

    test(
      'R13.4 sem chave e sem banco, gera 32 bytes em hex e guarda',
      () async {
        final keychain = _installKeychain();

        final key = await loadOrCreateKey(storage: keyStorage, directory: dir);

        expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(keychain.values, {_keyName: key});
      },
    );

    test('R13.4 com chave guardada, reusa sem gravar', () async {
      final keychain = _installKeychain({_keyName: _key});
      file.writeAsBytesSync(bytes);

      final key = await loadOrCreateKey(storage: keyStorage, directory: dir);

      expect(key, _key);
      expect(keychain.writes, isEmpty);
    });

    test('R13.4 valor lido que não é chave é recusado', () async {
      file.writeAsBytesSync(bytes);
      final keychain = _installKeychain({_keyName: 'Data has been reset'});

      await expectLater(
        loadOrCreateKey(storage: keyStorage, directory: dir),
        throwsA(isA<EncryptionKeyUnreadableException>()),
      );

      expect(keychain.writes, isEmpty);
      expect(file.readAsBytesSync(), bytes);
    });

    test('R13.4 chave que não ficou guardada é recusada', () async {
      _installKeychain(const {}, true);

      await expectLater(
        loadOrCreateKey(storage: keyStorage, directory: dir),
        throwsA(isA<EncryptionKeyUnreadableException>()),
      );
    });

    test(
      'R13.4 no iOS a chave só abre depois do primeiro desbloqueio e não migra',
      () async {
        final keychain = _installKeychain();
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        await loadOrCreateKey(storage: keyStorage, directory: dir);

        expect(keychain.calls.map((c) => c.method), ['read', 'write', 'read']);
        for (final call in keychain.calls) {
          expect(
            call.options['accessibility'],
            KeychainAccessibility.first_unlock_this_device.name,
          );
        }
      },
    );

    test('R13.4 no Android um erro de leitura não apaga a chave', () async {
      final keychain = _installKeychain();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      await loadOrCreateKey(storage: keyStorage, directory: dir);

      expect(keychain.calls.map((c) => c.method), ['read', 'write', 'read']);
      for (final call in keychain.calls) {
        expect(call.options, {
          ...AndroidOptions.defaultOptions.params,
          'resetOnError': 'false',
        });
      }
    });
  });
}
