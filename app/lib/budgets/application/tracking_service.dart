import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../categories/data/categories_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../transactions/application/transactions_service.dart';
import '../data/budgets_repository.dart';

/// O limite escolhido no editor de teto (T12) ou no onboarding (T01).
@immutable
class BudgetTarget {
  /// [basisPoints]: 12,5% = 1250.
  const BudgetTarget.percent(int basisPoints)
    : kind = BudgetKind.percentOfIncome,
      value = basisPoints;

  const BudgetTarget.fixed(int amountCents)
    : kind = BudgetKind.fixedAmount,
      value = amountCents;

  final BudgetKind kind;
  final int value;
}

/// Pedido que a regra não aceita. A tela não oferece a ação; isto é a
/// garantia no serviço.
class TrackingRejected implements Exception {
  const TrackingRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

/// R3 e R10: o que acompanhar e com que teto. Mudanças valem a partir do mês
/// corrente; meses passados não são reescritos (R10.6).
class TrackingService {
  TrackingService({
    required CategoriesRepository categories,
    required BudgetsRepository budgets,
    required InTransaction inTransaction,
    required DateTime Function() clock,
    Uuid uuid = const Uuid(),
  }) : _categories = categories,
       _budgets = budgets,
       _inTransaction = inTransaction,
       _clock = clock,
       _uuid = uuid;

  final CategoriesRepository _categories;
  final BudgetsRepository _budgets;
  final InTransaction _inTransaction;
  final DateTime Function() _clock;
  final Uuid _uuid;

  YearMonth get _month => YearMonth.of(_clock());

  /// R3.1 / R3.4: deixar de acompanhar encerra o teto; lançamentos existentes
  /// não mudam. R3.6 / §6: entrada e categoria técnica nunca são acompanhadas.
  Future<void> setTracked(String categoryId, {required bool tracked}) =>
      _inTransaction(() async {
        final category = await _category(categoryId);
        if (tracked && !isTrackable(category.systemKey, category.nature)) {
          throw TrackingRejected('${category.name} não pode ser acompanhada');
        }
        if (!tracked) await _endActive(categoryId);
        await _categories.setTracked(categoryId, tracked: tracked);
      });

  /// R10.1 / R10.6: um teto ativo por categoria; trocar encerra o atual no
  /// mês anterior. R3.3: só em categoria acompanhada.
  Future<void> setBudget(String categoryId, BudgetTarget target) =>
      _inTransaction(() async {
        final category = await _category(categoryId);
        final trackable = isTrackable(category.systemKey, category.nature);
        if (!canHaveBudget(tracked: category.tracked, trackable: trackable)) {
          throw TrackingRejected('Só categoria acompanhada tem teto');
        }
        if (target.value <= 0) {
          throw const TrackingRejected('O teto precisa ser maior que zero');
        }
        final month = _month;
        final created = Budget(
          id: _uuid.v4(),
          categoryId: categoryId,
          kind: target.kind,
          basisPoints: target.kind == BudgetKind.percentOfIncome
              ? target.value
              : null,
          amountCents: target.kind == BudgetKind.fixedAmount
              ? target.value
              : null,
          validFrom: month,
        );
        final current = activeBudget(categoryId, month, await _budgets.all());
        if (current == null) return _budgets.insert(created);
        final change = replaceBudget(current, created, month);
        await _budgets.applyReplacement(
          closed: change.closed,
          removedId: change.removedId,
          created: change.created,
        );
      });

  /// "Sem teto": a categoria segue acompanhada, só sem limite (R3.3).
  Future<void> clearBudget(String categoryId) => _endActive(categoryId);

  Future<void> _endActive(String categoryId) async {
    final month = _month;
    final current = activeBudget(categoryId, month, await _budgets.all());
    if (current == null) return;
    final (:closed, :removedId) = endBudget(current, month);
    await _budgets.applyClosing(closed: closed, removedId: removedId);
  }

  Future<CategoryRow> _category(String id) async {
    final row = await _categories.byId(id);
    if (row == null) throw TrackingRejected('Categoria $id não existe');
    return row;
  }
}

final trackingServiceProvider = Provider(
  (ref) => TrackingService(
    categories: ref.watch(categoriesRepositoryProvider),
    budgets: ref.watch(budgetsRepositoryProvider),
    inTransaction: ref.watch(appDatabaseProvider).transaction,
    clock: ref.watch(clockProvider),
  ),
);
