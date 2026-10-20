import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';

/// Categorias não arquivadas, na ordem de criação (a da §6 para as de
/// sistema).
final categoriesProvider = StreamProvider<List<CategoryRow>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchActive(),
);
