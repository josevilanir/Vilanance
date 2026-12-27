import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notification_suggestions/application/suggestion_intake.dart';
import 'app_database.dart';
import 'database_provider.dart';
import 'seed.dart';

/// R13.6: apaga tudo e volta ao estado da primeira execução (seed da §6,
/// Carteira e configurações padrão, com o onboarding por fazer). O arquivo
/// cifrado e a chave continuam os mesmos.
Future<void> wipeAllData(AppDatabase db) => db.transaction(() async {
  // As tabelas são declaradas das referenciadas para as que referenciam; ao
  // contrário, nenhuma chave estrangeira fica órfã no meio do caminho.
  for (final table in db.allTables.toList().reversed) {
    await db.delete(table).go();
  }
  await seedDatabase(db);
});

final wipeAllDataProvider = Provider<Future<void> Function()>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final intake = ref.watch(suggestionIntakeProvider);
  return () => intake.eraseWith(() => wipeAllData(db));
});
