import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:vilanance/database/encrypted_executor.dart';

const _key = '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
const _otherKey =
    'ffeeddccbbaa99887766554433221100ffeeddccbbaa99887766554433221100';
const _plainHeader = 'SQLite format 3';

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
}
