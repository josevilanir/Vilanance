import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../settings/data/settings_repository.dart';

class InvestmentGoalService {
  InvestmentGoalService(this._settings);

  final SettingsRepository _settings;

  Future<void> setGoal(int? cents) {
    if (cents != null && cents < 0) {
      throw ArgumentError.value(cents, 'cents', 'não pode ser negativo');
    }
    return _settings.update(
      AppSettingsCompanion(
        investmentGoalCents: Value(cents == 0 ? null : cents),
      ),
    );
  }
}

final investmentGoalServiceProvider = Provider(
  (ref) => InvestmentGoalService(ref.watch(settingsRepositoryProvider)),
);
