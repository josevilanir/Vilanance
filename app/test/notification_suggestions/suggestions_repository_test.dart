import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/notification_suggestions/data/suggestions_repository.dart';

import '../support/test_database.dart';

const _nubank = 'com.nu.production';
const _bb = 'br.com.bb.android';
final _now = DateTime.utc(2026, 12, 27, 12);

void main() {
  late AppDatabase db;
  late SuggestionsRepository repo;

  setUp(() {
    db = openTestDatabase();
    repo = SuggestionsRepository(db);
  });
  tearDown(() => db.close());

  Future<bool> understood(
    String key, {
    String package = _nubank,
    String? fingerprint,
    DateTime? postedAt,
    int installments = 1,
  }) => repo.saveUnderstood(
    noticeKey: key,
    package: package,
    fingerprint: fingerprint ?? 'fp-$key',
    postedAt: postedAt ?? _now,
    amountCents: 4590,
    merchant: 'Padaria',
    kind: BankNoticeKind.creditPurchase,
    installments: installments,
    now: _now,
  );

  Future<bool> unread(String key, {DateTime? postedAt}) => repo.saveUnread(
    noticeKey: key,
    package: _bb,
    fingerprint: 'fp-$key',
    postedAt: postedAt ?? _now,
    rawText: 'Aviso $key de R\$ 1,00',
    now: _now,
  );

  Future<List<SuggestionRow>> all() =>
      db.select(db.notificationSuggestions).get();

  Future<String> idOf(String key) async =>
      (await all()).singleWhere((r) => r.noticeKey == key).id;

  test('R14.2 grava o aviso entendido como pendente, sem o texto', () async {
    final local = DateTime(2026, 12, 26, 9, 30);

    expect(await understood('k', postedAt: local, installments: 3), isTrue);

    final row = (await repo.pending()).single;
    expect(row.status, SuggestionStatus.pending);
    expect(row.noticeKey, 'k');
    expect(row.package, _nubank);
    expect(row.fingerprint, 'fp-k');
    expect(row.postedAt.isUtc, isTrue);
    expect(row.postedAt, local.toUtc());
    expect(row.createdAt, _now);
    expect(row.amountCents, 4590);
    expect(row.merchant, 'Padaria');
    expect(row.kind, BankNoticeKind.creditPurchase);
    expect(row.installments, 3);
    expect(row.chosenAccountId, isNull);
    expect(row.chosenCategoryId, isNull);
    expect(row.rawText, isNull);
  });

  test(
    'R14.9 grava o não entendido com o texto e fora das pendentes',
    () async {
      expect(await unread('u'), isTrue);

      final row = (await repo.watchUnread().first).single;
      expect(row.status, SuggestionStatus.unread);
      expect(row.rawText, 'Aviso u de R\$ 1,00');
      expect(row.amountCents, isNull);
      expect(row.merchant, isNull);
      expect(row.kind, isNull);
      expect(row.installments, 1);
      expect(await repo.pending(), isEmpty);
    },
  );

  test('R14.4 a mesma chave entra uma vez só', () async {
    expect(await understood('k'), isTrue);
    expect(await understood('k', fingerprint: 'outra'), isFalse);
    expect(await unread('k'), isFalse);

    final row = (await all()).single;
    expect(row.fingerprint, 'fp-k');
    expect(row.status, SuggestionStatus.pending);
  });

  test('R14.4 devolve os carimbos da mesma chave ou impressão em qualquer '
      'situação', () async {
    await understood('chave', fingerprint: 'x');
    await understood('descartada', fingerprint: 'alvo');
    await repo.changeStatus(
      await idOf('descartada'),
      from: SuggestionStatus.pending,
      to: SuggestionStatus.discarded,
    );
    await unread('lida');
    await understood('outra', fingerprint: 'y');

    final byBoth = await repo.stampsLike(
      noticeKey: 'chave',
      fingerprint: 'alvo',
    );
    final byUnread = await repo.stampsLike(
      noticeKey: 'nova',
      fingerprint: 'fp-lida',
    );

    expect(byBoth.map((s) => s.noticeKey), {'chave', 'descartada'});
    final stamp = byUnread.single;
    expect(stamp.noticeKey, 'lida');
    expect(stamp.package, _bb);
    expect(stamp.fingerprint, 'fp-lida');
    expect(stamp.postedAt, _now);
    expect(isRepeatedNotice(stamp, byUnread), isTrue);
  });

  test('R14.2 observa e lê só as pendentes, da mais nova', () async {
    await understood('velha', postedAt: DateTime.utc(2026, 12, 20));
    await understood('nova', postedAt: DateTime.utc(2026, 12, 26));
    await understood('meio', postedAt: DateTime.utc(2026, 12, 23));
    await unread('u');
    final counts = expectLater(
      repo.watchPending().map((rows) => rows.map((r) => r.noticeKey)),
      emitsInOrder([
        ['nova', 'meio', 'velha'],
        ['nova', 'velha'],
      ]),
    );
    await pumpEventQueue();

    await repo.changeStatus(
      await idOf('meio'),
      from: SuggestionStatus.pending,
      to: SuggestionStatus.accepted,
    );

    await counts;
    expect((await repo.pending()).map((r) => r.noticeKey), ['nova', 'velha']);
  });

  test('R14.3 lê pelo id e devolve nulo quando não existe', () async {
    await understood('k');
    await understood('z');

    expect((await repo.byId(await idOf('z')))!.noticeKey, 'z');
    expect(await repo.byId('nada'), isNull);
  });

  test('R14.3 aceitar duas vezes muda uma só, e dá para voltar', () async {
    await understood('k');
    await understood('z');
    final id = await idOf('k');
    Future<bool> move(SuggestionStatus from, SuggestionStatus to) =>
        repo.changeStatus(id, from: from, to: to);

    expect(
      await move(SuggestionStatus.pending, SuggestionStatus.accepted),
      isTrue,
    );
    expect(
      await move(SuggestionStatus.pending, SuggestionStatus.accepted),
      isFalse,
    );
    expect(
      await move(SuggestionStatus.pending, SuggestionStatus.discarded),
      isFalse,
    );
    expect((await repo.byId(id))!.status, SuggestionStatus.accepted);
    expect((await repo.pending()).single.noticeKey, 'z');

    expect(
      await move(SuggestionStatus.accepted, SuggestionStatus.pending),
      isTrue,
    );
    expect(await repo.pending(), hasLength(2));
  });

  test('R14.3 guarda a conta e a categoria escolhidas', () async {
    await understood('k');
    await understood('z');
    final id = await idOf('k');
    final account = await AccountsRepository(db).create(
      name: 'Nubank',
      institution: Institution.nubank,
      kind: AccountKind.creditCard,
    );
    final category = (await CategoriesRepository(
      db,
    ).systemIds())[SystemCategory.groceries]!;

    await repo.chooseAccount(id, account);
    expect((await repo.byId(id))!.chosenCategoryId, isNull);
    await repo.chooseCategory(id, category);

    final row = (await repo.byId(id))!;
    expect(row.chosenAccountId, account);
    expect(row.chosenCategoryId, category);
    final other = (await repo.byId(await idOf('z')))!;
    expect(other.chosenAccountId, isNull);
    expect(other.chosenCategoryId, isNull);
  });

  test('R14.3 não aceita conta nem categoria que não existe', () async {
    await understood('k');
    final id = await idOf('k');

    await expectLater(repo.chooseAccount(id, 'nada'), throwsA(anything));
    await expectLater(repo.chooseCategory(id, 'nada'), throwsA(anything));
  });

  test('R14.9 observa os não entendidos, do mais novo', () async {
    await unread('velho', postedAt: DateTime.utc(2026, 12, 20));
    await unread('novo', postedAt: DateTime.utc(2026, 12, 26));
    await understood('k');

    final rows = await repo.watchUnread().first;

    expect(rows.map((r) => r.noticeKey), ['novo', 'velho']);
  });

  test('R14.9 a limpeza mantém os 20 não entendidos mais novos', () async {
    for (var i = 0; i < 22; i++) {
      await unread('u$i', postedAt: _now.subtract(Duration(hours: i)));
    }

    await repo.pruneUnread(now: _now);

    final rows = await repo.watchUnread().first;
    expect(rows.map((r) => r.noticeKey), [for (var i = 0; i < 20; i++) 'u$i']);
  });

  test('R14.9 a limpeza tira o não entendido com mais de 30 dias', () async {
    final limit = _now.subtract(const Duration(days: 30));
    await unread('no limite', postedAt: limit);
    await unread(
      'passou',
      postedAt: limit.subtract(const Duration(seconds: 1)),
    );

    await repo.pruneUnread(now: _now.toLocal());

    expect((await all()).map((r) => r.noticeKey), ['no limite']);
  });

  test('R14.9 a limpeza não toca em pendente, aceita nem descartada', () async {
    final old = _now.subtract(const Duration(days: 90));
    for (var i = 0; i < 25; i++) {
      await understood('k$i', postedAt: old);
    }
    await repo.changeStatus(
      await idOf('k0'),
      from: SuggestionStatus.pending,
      to: SuggestionStatus.accepted,
    );
    await repo.changeStatus(
      await idOf('k1'),
      from: SuggestionStatus.pending,
      to: SuggestionStatus.discarded,
    );
    await unread('u', postedAt: old);

    await repo.pruneUnread(now: _now);

    expect(await all(), hasLength(25));
    expect(await repo.watchUnread().first, isEmpty);
  });

  test('R14.3 participa da transação aberta por fora', () async {
    await understood('k');
    final id = await idOf('k');

    await expectLater(
      db.transaction(() async {
        await repo.changeStatus(
          id,
          from: SuggestionStatus.pending,
          to: SuggestionStatus.accepted,
        );
        await understood('dentro');
        throw StateError('desfaz');
      }),
      throwsStateError,
    );

    expect((await all()).single.status, SuggestionStatus.pending);
  });
}
