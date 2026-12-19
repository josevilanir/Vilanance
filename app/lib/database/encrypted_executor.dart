import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

const _keyName = 'vilanance.db.key';
const _fileName = 'vilanance.db';

/// SQLCipher ausente: o `PRAGMA key` falharia em silêncio e o banco ficaria em
/// texto puro. Melhor não abrir (R13.4).
class CipherUnavailableException implements Exception {
  @override
  String toString() =>
      'SQLCipher não está disponível: o banco não seria criptografado.';
}

class EncryptionKeyMissingException implements Exception {
  @override
  String toString() =>
      'A chave do banco não foi encontrada, mas o banco existe no aparelho: '
      'gerar outra chave deixaria os dados ilegíveis.';
}

class EncryptionKeyUnreadableException implements Exception {
  @override
  String toString() =>
      'O armazenamento seguro não devolveu uma chave válida para o banco.';
}

final _keyPattern = RegExp(r'^[0-9a-f]{64}$');

const keyStorage = FlutterSecureStorage(
  aOptions: AndroidOptions(resetOnError: false),
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  ),
);

/// R13.4: banco cifrado com SQLCipher. A chave (32 bytes aleatórios) é gerada
/// na primeira execução e guardada no `flutter_secure_storage` (Keystore).
Future<QueryExecutor> openEncryptedExecutor({
  FlutterSecureStorage storage = keyStorage,
}) async {
  final dir = await getApplicationSupportDirectory();
  final key = await loadOrCreateKey(storage: storage, directory: dir);
  final file = File(p.join(dir.path, _fileName));

  return NativeDatabase.createInBackground(
    file,
    setup: (db) => configureCipher(db, key),
  );
}

@visibleForTesting
void configureCipher(Database db, String key) {
  if (db.select('PRAGMA cipher_version;').isEmpty) {
    throw CipherUnavailableException();
  }
  // Chave bruta em hex: dispensa o PBKDF2 do SQLCipher a cada abertura.
  db.execute("PRAGMA key = \"x'$key'\";");
}

@visibleForTesting
Future<String> loadOrCreateKey({
  required FlutterSecureStorage storage,
  required Directory directory,
}) async {
  final existing = await storage.read(key: _keyName);
  if (existing != null) {
    if (!_keyPattern.hasMatch(existing)) {
      throw EncryptionKeyUnreadableException();
    }
    return existing;
  }
  if (File(p.join(directory.path, _fileName)).existsSync()) {
    throw EncryptionKeyMissingException();
  }
  final random = Random.secure();
  final key = List.generate(
    32,
    (_) => random.nextInt(256),
  ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  await storage.write(key: _keyName, value: key);
  if (await storage.read(key: _keyName) != key) {
    throw EncryptionKeyUnreadableException();
  }
  return key;
}
