import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/security/data/device_authenticator.dart';
import 'package:vilanance/settings/data/settings_repository.dart';

import '../support/fake_authenticator.dart';
import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

final file = cardCsv(['2026-10-04,Cinemark,37.50'], name: 'compartilhada.csv');

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late FakeStatementFileSource files;
  late String card;

  setUp(() async {
    db = openTestDatabase();
    files = FakeStatementFileSource();
    card = await AccountsRepository(db).create(
      name: 'Nubank Cartão',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
      now: DateTime.utc(2026, 1, 1),
    );
  });

  testWidgets('o arquivo que abriu o app vai direto para o resultado', (
    tester,
  ) async {
    files.initialShare = file;
    await pumpApp(tester, db, files: files);
    expect(find.text('Confirmar e fechar período'), findsOneWidget);
    expect(find.text('compartilhada.csv'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('T00 o arquivo só é lido depois do desbloqueio', (tester) async {
    await SettingsRepository(
      db,
    ).update(const AppSettingsCompanion(biometricsEnabled: Value(true)));
    final auth = FakeAuthenticator()..hold = true;
    files.initialShare = file;
    await pumpApp(tester, db, files: files, authenticator: auth);
    expect(find.text('Desbloquear'), findsOneWidget);
    expect(await db.select(db.importBatches).get(), isEmpty);

    auth.answer(AuthOutcome.success);
    await settle(tester);
    expect(find.text('Confirmar e fechar período'), findsOneWidget);
    expect(find.text('compartilhada.csv'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('arquivo compartilhado com o app aberto também', (tester) async {
    await pumpApp(tester, db, files: files);
    expect(find.text('Confirmar e fechar período'), findsNothing);
    files.share(file);
    await settle(tester);
    expect(find.text('Confirmar e fechar período'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('R5.1 arquivo repetido só avisa', (tester) async {
    await db
        .into(db.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            id: 'antigo',
            accountId: Value(card),
            fileName: 'compartilhada.csv',
            fileHash: parseStatement(file.bytes).fileHash,
            format: 'nubankCardCsv',
            status: BatchStatus.confirmed,
            createdAt: DateTime.utc(2026, 10, 1),
            confirmedAt: Value(DateTime.utc(2026, 10, 2)),
          ),
        );
    await pumpApp(tester, db, files: files);
    files.share(file);
    await settle(tester);
    expect(find.text('Este arquivo já foi recebido em 02/10.'), findsOneWidget);
    expect(find.text('Confirmar e fechar período'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('R4.7 com lote pendente, avisa e abre o pendente', (
    tester,
  ) async {
    await pumpApp(tester, db, files: files);
    files.share(file);
    await settle(tester);
    files.share(cardCsv(['2026-10-05,Outro,10.00'], name: 'outra.csv'));
    await settle(tester);
    expect(
      find.text('Termine ou descarte o recebimento pendente antes de outro.'),
      findsOneWidget,
    );
    expect(find.text('compartilhada.csv'), findsOneWidget);
    expect(await db.select(db.importBatches).get(), hasLength(1));
    await unmountApp(tester);
  });
}
