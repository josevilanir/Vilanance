import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

/// Contas não arquivadas, na ordem de criação.
final accountsProvider = StreamProvider<List<AccountRow>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchActive(),
);

/// Para **mostrar** o que já foi lançado. Para escolher, use
/// [accountsProvider]: arquivada não é oferecida.
final allAccountsProvider = StreamProvider<List<AccountRow>>(
  (ref) => ref.watch(accountsRepositoryProvider).watchAll(),
);
