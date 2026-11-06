import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/settings/application/settings_service.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repository;
  late SettingsService service;

  setUp(() {
    db = openTestDatabase();
    repository = SettingsRepository(db);
    service = SettingsService(repository);
  });

  tearDown(() => db.close());

  group('R10.3 renda de referência', () {
    test('grava o valor', () async {
      await service.setReferenceIncome(800000);
      expect((await repository.get()).referenceIncomeCents, 800000);
    });

    test('zero apaga, como nulo', () async {
      await service.setReferenceIncome(800000);
      await service.setReferenceIncome(0);
      expect((await repository.get()).referenceIncomeCents, isNull);

      await service.setReferenceIncome(800000);
      await service.setReferenceIncome(null);
      expect((await repository.get()).referenceIncomeCents, isNull);
    });

    test('negativo é recusado', () async {
      expect(() => service.setReferenceIncome(-1), throwsArgumentError);
    });
  });
}
