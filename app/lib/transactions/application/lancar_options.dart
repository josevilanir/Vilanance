import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

@immutable
class LancarOptions {
  const LancarOptions({
    required this.tracked,
    required this.others,
    required this.income,
    required this.accounts,
    required this.defaultAccountId,
  });

  final List<CategoryRow> tracked;
  final List<CategoryRow> others;
  final List<CategoryRow> income;
  final List<AccountRow> accounts;

  final String defaultAccountId;

  List<CategoryRow> get all => [...tracked, ...others, ...income];
}

final lancarOptionsProvider = FutureProvider.autoDispose<LancarOptions>((
  ref,
) async {
  final categories = await ref.watch(categoriesRepositoryProvider).all();
  final accounts = await ref.watch(accountsRepositoryProvider).active();
  final settings = await ref.watch(settingsRepositoryProvider).get();
  final active = categories.where((c) => !c.archived);
  final expense = active.where((c) => c.nature == CategoryNature.expense);
  final wallet = accounts.firstWhere((a) => a.kind == AccountKind.wallet);
  final last = settings.lastManualAccountId;
  return LancarOptions(
    tracked: expense.where((c) => c.tracked).toList(),
    others: expense.where((c) => !c.tracked).toList(),
    income: active.where((c) => c.nature == CategoryNature.income).toList(),
    accounts: accounts,
    defaultAccountId: accounts.any((a) => a.id == last) ? last! : wallet.id,
  );
});
