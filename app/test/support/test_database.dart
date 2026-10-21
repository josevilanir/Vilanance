import 'dart:ffi';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/open.dart';
import 'package:vilanance/database/app_database.dart';

/// Banco em memória, sem cifra, para testes de repositório.
///
/// No host Windows o pacote `sqlite3` procura `sqlite3.dll`, que o Windows não
/// traz; o `winsqlite3.dll` do sistema é a mesma biblioteca com outro nome.
AppDatabase openTestDatabase() {
  useHostSqlite();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

void useHostSqlite() {
  if (Platform.isWindows) {
    open.overrideFor(
      OperatingSystem.windows,
      () => DynamicLibrary.open('winsqlite3.dll'),
    );
  }
}
