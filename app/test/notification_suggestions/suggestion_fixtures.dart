import 'package:finance_core/finance_core.dart';
import 'package:statement_parser/statement_parser.dart';
import 'package:vilanance/accounts/data/accounts_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/notification_suggestions/data/suggestions_repository.dart';

const nubankPackage = 'com.nu.production';
const bbPackage = 'br.com.bb.android';

Future<String> addAccount(
  AppDatabase db, {
  String name = 'Nubank Cartão',
  Institution institution = Institution.nubank,
  AccountKind kind = AccountKind.creditCard,
}) => AccountsRepository(db).create(
  name: name,
  institution: institution,
  kind: kind,
  now: DateTime.utc(2026),
);

Future<String> addSuggestion(
  AppDatabase db, {
  String merchant = 'UBER',
  int cents = 1000,
  DateTime? postedAt,
  BankNoticeKind kind = BankNoticeKind.creditPurchase,
  String package = nubankPackage,
  int installments = 1,
}) async {
  final repository = SuggestionsRepository(db);
  final before = {for (final s in await repository.pending()) s.id};
  final key = 'k${(await db.select(db.notificationSuggestions).get()).length}';
  await repository.saveUnderstood(
    noticeKey: key,
    package: package,
    fingerprint: key,
    postedAt: postedAt ?? DateTime.utc(2026, 10, 19, 12),
    amountCents: cents,
    merchant: merchant,
    kind: kind,
    installments: installments,
    now: DateTime.utc(2026, 10, 19, 12),
  );
  return (await repository.pending())
      .singleWhere((s) => !before.contains(s.id))
      .id;
}
