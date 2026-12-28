import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/database_provider.dart';
import 'package:vilanance/database/encrypted_executor.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/theme/font_license.dart';

import 'demo_seed.dart';

const _isResetRequested = bool.fromEnvironment('DEMO_RESET');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicense();
  await initDateFormats();
  final database = AppDatabase(await openEncryptedExecutor());
  await seedDemoData(
    database,
    today: DateTime.now(),
    reset: kDebugMode && _isResetRequested,
  );
  runApp(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
      child: const VilananceApp(),
    ),
  );
}
