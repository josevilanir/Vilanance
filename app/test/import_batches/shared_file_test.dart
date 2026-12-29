import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/app.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/home/presentation/home_screen.dart';
import 'package:vilanance/import_batches/data/statement_file_source.dart';
import 'package:vilanance/import_batches/presentation/receipt_screen.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/security/data/device_authenticator.dart';
import 'package:vilanance/settings/data/settings_repository.dart';
import 'package:vilanance/shell/router.dart';

import '../support/fake_authenticator.dart';
import '../support/fake_statement_files.dart';
import '../support/pump_app.dart';
import '../support/test_database.dart';

final file = cardCsv(['2026-10-04,Cinemark,37.50'], name: 'compartilhada.csv');
final brokenFile = cardCsv(['2026-10-06,Padaria,12.00'], name: 'quebrada.csv');

const receiveFailed = 'Não consegui receber o arquivo. Tente de novo.';
const openFailed = 'Não consegui abrir o arquivo. Tente de novo.';
const secret = 'segredo Padaria 12.00';

Future<List<String>> capturingLogs(Future<void> Function() body) async {
  final logs = <String>[];
  final original = debugPrint;
  debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
  try {
    await body();
  } finally {
    debugPrint = original;
  }
  return logs;
}

Future<void> expectFileName(WidgetTester tester) async {
  final open = find.text('Ver o lançamento');
  await tester.scrollUntilVisible(open, 200);
  await tester.tap(open);
  await settle(tester);
  expect(find.text('compartilhada.csv'), findsOneWidget);
}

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
    await expectFileName(tester);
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
    await expectFileName(tester);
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

  testWidgets('com o Recebimento já aberto, não empilha outro', (tester) async {
    await pumpApp(tester, db, files: files);
    await tester.tap(find.byIcon(Icons.error_outline_rounded));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Receber'));
    await settle(tester);
    files.share(file);
    await settle(tester);
    expect(find.text('Confirmar e fechar período'), findsOneWidget);
    expect(find.byType(ReceiptScreen, skipOffstage: false), findsOneWidget);

    await tester.tap(find.byTooltip('Sair'));
    await settle(tester);
    expect(find.byType(ReceiptScreen, skipOffstage: false), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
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
    await expectFileName(tester);
    expect(await db.select(db.importBatches).get(), hasLength(1));
    await unmountApp(tester);
  });

  group('R13.2 arquivo que chega com o app em segundo plano', () {
    late FakeAuthenticator auth;
    late DateTime now;
    final unlockButton = find.text('Desbloquear');
    final receipt = find.text('Confirmar e fechar período');

    setUp(() async {
      await SettingsRepository(
        db,
      ).update(const AppSettingsCompanion(biometricsEnabled: Value(true)));
      auth = FakeAuthenticator();
      now = testToday;
    });

    Future<void> pump(WidgetTester tester) => pumpApp(
      tester,
      db,
      files: files,
      authenticator: auth,
      clock: () => now,
    );

    Future<bool> nothingRead() async =>
        (await db.select(db.importBatches).get()).isEmpty;

    testWidgets(
      'além do tempo, entregue antes da volta: só depois do desbloqueio',
      (tester) async {
        await pump(tester);
        auth.hold = true;
        await background(
          tester,
          whileAway: () async {
            now = now.add(const Duration(seconds: 30));
            files.share(file);
            await settle(tester);
          },
        );
        expect(unlockButton, findsOneWidget);
        expect(await nothingRead(), isTrue);
        expect(receipt, findsNothing);

        auth.answer(AuthOutcome.success);
        await settle(tester);
        expect(receipt, findsOneWidget);
        await unmountApp(tester);
      },
    );

    testWidgets(
      'além do tempo, entregue depois da volta: só depois do desbloqueio',
      (tester) async {
        await pump(tester);
        auth.hold = true;
        await background(
          tester,
          whileAway: () async => now = now.add(const Duration(seconds: 30)),
        );
        files.share(file);
        await settle(tester);
        expect(unlockButton, findsOneWidget);
        expect(await nothingRead(), isTrue);
        expect(receipt, findsNothing);

        auth.answer(AuthOutcome.success);
        await settle(tester);
        expect(receipt, findsOneWidget);
        await unmountApp(tester);
      },
    );

    testWidgets('dentro do tempo, entregue antes da volta: lido ao voltar', (
      tester,
    ) async {
      await pump(tester);
      await background(
        tester,
        whileAway: () async {
          now = now.add(const Duration(seconds: 10));
          files.share(file);
          await settle(tester);
          expect(await nothingRead(), isTrue);
        },
      );
      expect(unlockButton, findsNothing);
      expect(receipt, findsOneWidget);
      expect(auth.prompts, 1);
      await unmountApp(tester);
    });

    for (final (name, states) in [
      ('inactive', [AppLifecycleState.inactive]),
      ('hidden', [AppLifecycleState.inactive, AppLifecycleState.hidden]),
    ]) {
      testWidgets('com o app só em $name, espera o app voltar', (tester) async {
        await pump(tester);
        states.forEach(tester.binding.handleAppLifecycleStateChanged);
        files.share(file);
        await settle(tester);
        expect(await nothingRead(), isTrue);

        states.reversed
            .skip(1)
            .followedBy([AppLifecycleState.resumed])
            .forEach(tester.binding.handleAppLifecycleStateChanged);
        await settle(tester);
        expect(receipt, findsOneWidget);
        await unmountApp(tester);
      });
    }
  });

  group('erro inesperado', () {
    Future<void> failInsert(String table, [String when = '']) =>
        db.customStatement(
          'CREATE TRIGGER fail_$table BEFORE INSERT ON $table $when '
          "BEGIN SELECT RAISE(ABORT, '$secret'); END",
        );

    Future<void> failBrokenFile() =>
        failInsert('import_batches', "WHEN NEW.file_name = 'quebrada.csv'");

    void expectSafeLog(List<String> logs, String type) {
      final log = logs.join('\n');
      expect(log, contains(type));
      expect(log, contains('.dart'));
      expect(log, isNot(contains(secret)));
      expect(find.textContaining(secret), findsNothing);
      expect(find.textContaining(type), findsNothing);
    }

    testWidgets('ao receber avisa e o arquivo seguinte da fila é lido', (
      tester,
    ) async {
      await failBrokenFile();
      await pumpApp(tester, db, files: files);
      final logs = await capturingLogs(
        () => background(
          tester,
          whileAway: () async {
            files.share(brokenFile);
            files.share(file);
            await settle(tester);
          },
        ),
      );
      expect(find.text(receiveFailed), findsOneWidget);
      await expectFileName(tester);
      expect(await db.select(db.importBatches).get(), hasLength(1));
      expectSafeLog(logs, 'SqliteException');
      await unmountApp(tester);
    });

    testWidgets('ao criar a conta do arquivo também avisa', (tester) async {
      await AccountsRepository(db).archive(card);
      await failInsert('accounts');
      await pumpApp(tester, db, files: files);
      final logs = await capturingLogs(() async {
        files.share(brokenFile);
        await settle(tester);
        await tester.tap(find.text('Criar conta “Nubank Cartão”'));
        await settle(tester);
        await tester.tap(find.text('Salvar'));
        await settle(tester);
      });
      expect(find.text(receiveFailed), findsOneWidget);
      expect(await db.select(db.importBatches).get(), isEmpty);
      expectSafeLog(logs, 'SqliteException');
      await unmountApp(tester);
    });

    testWidgets('no arquivo que abriu o app avisa', (tester) async {
      files.takeError = StateError(secret);
      final logs = await capturingLogs(() => pumpApp(tester, db, files: files));
      expect(find.text(openFailed), findsOneWidget);
      expectSafeLog(logs, 'StateError');
      await unmountApp(tester);
    });

    for (final (name, error, message) in [
      ('erro inesperado', StateError(secret), openFailed),
      (
        'erro de arquivo',
        const StatementFileException('Arquivo maior que 5 MB'),
        'Não consegui abrir o arquivo: Arquivo maior que 5 MB.',
      ),
    ]) {
      testWidgets('T00 $name com o app bloqueado avisa depois do desbloqueio', (
        tester,
      ) async {
        await SettingsRepository(
          db,
        ).update(const AppSettingsCompanion(biometricsEnabled: Value(true)));
        final auth = FakeAuthenticator()..hold = true;
        files.takeError = error;
        await capturingLogs(
          () => pumpApp(tester, db, files: files, authenticator: auth),
        );
        await tester.pump(const Duration(seconds: 10));
        await settle(tester);
        expect(find.text(message), findsNothing);
        auth.answer(AuthOutcome.success);
        await settle(tester);
        expect(find.text(message), findsOneWidget);
        await unmountApp(tester);
      });
    }

    testWidgets('no compartilhamento com o app aberto avisa', (tester) async {
      await pumpApp(tester, db, files: files);
      final logs = await capturingLogs(() async {
        files.shareError(StateError(secret));
        await settle(tester);
      });
      expect(find.text(openFailed), findsOneWidget);
      expectSafeLog(logs, 'StateError');
      await unmountApp(tester);
    });

    Future<void> pickFile(WidgetTester tester) async {
      await pumpApp(tester, db, files: files);
      unawaited(
        ProviderScope.containerOf(
          tester.element(find.byType(VilananceApp)),
        ).read(routerProvider).push(Routes.receipt),
      );
      await settle(tester);
      await tester.tap(find.text('Escolher arquivo'));
      await settle(tester);
    }

    testWidgets('em "Escolher arquivo", ao abrir o seletor, avisa', (
      tester,
    ) async {
      files.pickError = StateError(secret);
      final logs = await capturingLogs(() => pickFile(tester));
      expect(find.text(openFailed), findsOneWidget);
      expectSafeLog(logs, 'StateError');
      await unmountApp(tester);
    });

    testWidgets('em "Escolher arquivo", ao gravar o lote, avisa', (
      tester,
    ) async {
      await failBrokenFile();
      files.nextPick = brokenFile;
      final logs = await capturingLogs(() => pickFile(tester));
      expect(find.text(receiveFailed), findsOneWidget);
      expect(await db.select(db.importBatches).get(), isEmpty);
      expectSafeLog(logs, 'SqliteException');
      await unmountApp(tester);
    });
  });
}
