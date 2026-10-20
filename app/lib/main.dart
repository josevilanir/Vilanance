import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'database/app_database.dart';
import 'database/database_provider.dart';
import 'database/encrypted_executor.dart';
import 'l10n/dates.dart';
import 'theme/font_license.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicense();
  await initDateFormats();
  final database = AppDatabase(await openEncryptedExecutor());
  runApp(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
      child: const VilananceApp(),
    ),
  );
}
