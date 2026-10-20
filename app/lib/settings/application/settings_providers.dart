import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

final settingsProvider = StreamProvider<SettingsRow>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// R13.5: valores ocultos (`R$ ••••`), lembrado entre aberturas.
final discreetModeProvider = Provider<bool>(
  (ref) => ref.watch(settingsProvider).value?.discreetMode ?? false,
);

/// Liga ou desliga o modo discreto (R13.5).
final toggleDiscreetModeProvider = Provider<Future<void> Function()>((ref) {
  final repository = ref.watch(settingsRepositoryProvider);
  return () async {
    final current = await repository.get();
    await repository.update(
      AppSettingsCompanion(discreetMode: Value(!current.discreetMode)),
    );
  };
});
