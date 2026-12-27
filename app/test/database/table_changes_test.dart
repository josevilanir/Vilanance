import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/table_changes.dart';

import '../notification_suggestions/suggestion_fixtures.dart';
import '../support/test_database.dart';

void main() {
  test(
    'cada leitura avisa só das suas tabelas, mesmo abertas juntas',
    () async {
      final db = openTestDatabase();
      addTearDown(db.close);
      var accounts = 0;
      var suggestions = 0;
      final open = [
        db.watchTables({db.accounts}).listen((_) => accounts++),
        db
            .watchTables({db.notificationSuggestions})
            .listen((_) => suggestions++),
      ];
      addTearDown(() {
        for (final s in open) {
          unawaited(s.cancel());
        }
      });
      await pumpEventQueue();
      expect((accounts, suggestions), (1, 1));

      await addSuggestion(db);
      await pumpEventQueue();
      expect((accounts, suggestions), (1, 2));

      await addAccount(db);
      await pumpEventQueue();
      expect((accounts, suggestions), (2, 2));
    },
  );
}
