import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../data/settings_repository.dart';

/// R13.2: opções de "Bloquear depois de", em segundos.
const lockAfterOptions = [0, 30, 60, 300];

/// T07: as preferências que não são de segurança do aparelho.
class SettingsService {
  SettingsService(this._settings);

  final SettingsRepository _settings;

  /// R10.3: base dos tetos em % enquanto as entradas não chegam. Nulo ou zero
  /// (campo vazio) apaga.
  Future<void> setReferenceIncome(int? cents) {
    if (cents != null && cents < 0) {
      throw ArgumentError.value(cents, 'cents', 'não pode ser negativo');
    }
    return _settings.update(
      AppSettingsCompanion(
        referenceIncomeCents: Value(cents == 0 ? null : cents),
      ),
    );
  }

  /// R13.2.
  Future<void> setLockAfterSeconds(int seconds) {
    if (!lockAfterOptions.contains(seconds)) {
      throw ArgumentError.value(seconds, 'seconds', 'fora das opções');
    }
    return _settings.update(
      AppSettingsCompanion(lockAfterSeconds: Value(seconds)),
    );
  }
}

final settingsServiceProvider = Provider(
  (ref) => SettingsService(ref.watch(settingsRepositoryProvider)),
);
