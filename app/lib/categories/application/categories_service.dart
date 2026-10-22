import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../budgets/application/tracking_service.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../transactions/application/transactions_service.dart';
import '../data/categories_repository.dart';

/// Ícone das categorias criadas pela pessoa (o app mostra a cor, não o ícone).
const userCategoryIcon = 'label';

/// Pedido que a regra não aceita. A tela já evita; isto é a garantia.
class CategoryRejected implements Exception {
  const CategoryRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

/// T09: criar, renomear, recolorir e arquivar. Categoria de sistema não é
/// excluída (§6); o acompanhamento passa pelo [TrackingService] (R3).
class CategoriesService {
  CategoriesService({
    required CategoriesRepository categories,
    required TrackingService tracking,
    required InTransaction inTransaction,
    required DateTime Function() clock,
  }) : _categories = categories,
       _tracking = tracking,
       _inTransaction = inTransaction,
       _clock = clock;

  final CategoriesRepository _categories;
  final TrackingService _tracking;
  final InTransaction _inTransaction;
  final DateTime Function() _clock;

  Future<String> create({
    required String name,
    required CategoryNature nature,
    int? colorHue,
  }) async {
    final trimmed = await _checkName(name, nature);
    return _categories.create(
      name: trimmed,
      nature: nature,
      icon: userCategoryIcon,
      colorHue: colorHue,
      now: _clock(),
    );
  }

  Future<void> update(String id, {required String name, int? colorHue}) async {
    final category = await _category(id);
    final trimmed = await _checkName(name, category.nature, except: id);
    await _categories.update(
      id,
      CategoriesCompanion(name: Value(trimmed), colorHue: Value(colorHue)),
    );
  }

  /// Sai das listas e das escolhas; os lançamentos continuam nela. Deixa de
  /// ser acompanhada e o teto é encerrado (R3.4).
  Future<void> archive(String id) => _inTransaction(() async {
    final category = await _category(id);
    if (!(category.systemKey?.canBeArchived ?? true)) {
      throw CategoryRejected(
        '${category.name} recebe lançamentos sozinha e não pode ser arquivada',
      );
    }
    if (category.tracked) await _tracking.setTracked(id, tracked: false);
    await _categories.update(
      id,
      const CategoriesCompanion(archived: Value(true)),
    );
  });

  Future<String> _checkName(
    String name,
    CategoryNature nature, {
    String? except,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const CategoryRejected('Informe o nome');
    final folded = foldForMatching(trimmed);
    final clash = (await _categories.all()).any(
      (c) =>
          c.id != except &&
          !c.archived &&
          c.nature == nature &&
          foldForMatching(c.name) == folded,
    );
    if (clash) throw CategoryRejected('Já existe a categoria $trimmed');
    return trimmed;
  }

  Future<CategoryRow> _category(String id) async {
    final row = await _categories.byId(id);
    if (row == null) throw CategoryRejected('Categoria $id não existe');
    return row;
  }
}

final categoriesServiceProvider = Provider(
  (ref) => CategoriesService(
    categories: ref.watch(categoriesRepositoryProvider),
    tracking: ref.watch(trackingServiceProvider),
    inTransaction: ref.watch(appDatabaseProvider).transaction,
    clock: ref.watch(clockProvider),
  ),
);
