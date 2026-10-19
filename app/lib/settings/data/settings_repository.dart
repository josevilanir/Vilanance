import '../../database/app_database.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<SettingsRow> get() => _db.select(_db.appSettings).getSingle();

  Stream<SettingsRow> watch() => _db.select(_db.appSettings).watchSingle();

  Future<void> update(AppSettingsCompanion changes) =>
      _db.update(_db.appSettings).write(changes);
}
