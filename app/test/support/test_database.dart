import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:vilanance/database/app_database.dart';

/// Banco em memória, sem cifra, para testes de repositório.
AppDatabase openTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}
