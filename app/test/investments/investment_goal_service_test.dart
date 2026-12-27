import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/investments/application/investment_goal_service.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late InvestmentGoalService service;

  setUp(() {
    db = openTestDatabase();
    service = InvestmentGoalService(SettingsRepository(db));
  });
  tearDown(() => db.close());

  Future<int?> goal() async =>
      (await SettingsRepository(db).get()).investmentGoalCents;

  test('R15.3 define, muda e apaga a meta', () async {
    expect(await goal(), isNull);
    await service.setGoal(50000);
    expect(await goal(), 50000);
    await service.setGoal(80000);
    expect(await goal(), 80000);
    await service.setGoal(null);
    expect(await goal(), isNull);
  });

  test('R15.3 meta zero é o mesmo que não ter meta', () async {
    await service.setGoal(50000);
    await service.setGoal(0);
    expect(await goal(), isNull);
  });

  test('R15.3 recusa meta negativa sem mudar a atual', () async {
    await service.setGoal(50000);
    expect(() => service.setGoal(-1), throwsArgumentError);
    expect(await goal(), 50000);
  });
}
