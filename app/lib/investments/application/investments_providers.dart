import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/database_provider.dart';

final investmentLedgerProvider = StreamProvider.autoDispose<List<LedgerEntry>>(
  (ref) => ref.watch(transactionsRepositoryProvider).watchInvestments(),
);
