import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

/// Categorias não arquivadas, na ordem de criação (a da §6 para as de
/// sistema).
final categoriesProvider = StreamProvider<List<CategoryRow>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchActive(),
);

/// Para **mostrar** o que já foi lançado (nome e cor). Para escolher, use
/// [categoriesProvider]: arquivada não é oferecida.
final allCategoriesProvider = StreamProvider<List<CategoryRow>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchAll(),
);

List<String> trackedExpenseIds(Iterable<CategoryRow> categories) => [
  for (final c in categories)
    if (c.tracked && !c.archived && c.nature == CategoryNature.expense) c.id,
];
