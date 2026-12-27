import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../transactions/application/manual_entry_service.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/suggestions_repository.dart';
import 'review_queue.dart';

@immutable
sealed class AcceptResult {
  const AcceptResult();
}

final class SuggestionAccepted extends AcceptResult {
  const SuggestionAccepted(
    this.transactionIds, {
    required this.inCompleteMonth,
  });

  final Set<String> transactionIds;
  final bool inCompleteMonth;
}

enum AcceptObstacle {
  accountMissing,
  held,
  covered,
  categoryMissing,
  unconfirmed,
  gone,
}

final class SuggestionNotAccepted extends AcceptResult {
  const SuggestionNotAccepted(this.obstacle, {this.item});

  final AcceptObstacle obstacle;
  final ReviewItem? item;
}

class SuggestionReviewService {
  SuggestionReviewService({
    required ReviewQueue queue,
    required SuggestionsRepository suggestions,
    required TransactionsRepository transactions,
    required ManualEntryService manualEntry,
  }) : _queue = queue,
       _suggestions = suggestions,
       _transactions = transactions,
       _manualEntry = manualEntry;

  final ReviewQueue _queue;
  final SuggestionsRepository _suggestions;
  final TransactionsRepository _transactions;
  final ManualEntryService _manualEntry;

  Future<AcceptResult> accept(
    String id, {
    String? accountId,
    String? categoryId,
    bool isConfirmed = false,
  }) => _transactions.atomically(() async {
    final item = await _queue.evaluate(
      id,
      accountId: accountId,
      categoryId: categoryId,
    );
    if (item == null) return const SuggestionNotAccepted(AcceptObstacle.gone);
    final obstacle = accountId != null && accountId != item.accountId
        ? AcceptObstacle.accountMissing
        : categoryId != null && categoryId != item.categoryId
        ? AcceptObstacle.categoryMissing
        : _obstacleOf(item, isConfirmed: isConfirmed);
    if (obstacle != null) return SuggestionNotAccepted(obstacle, item: item);

    final isMine = await _suggestions.changeStatus(
      id,
      from: SuggestionStatus.pending,
      to: SuggestionStatus.accepted,
    );
    if (!isMine) return const SuggestionNotAccepted(AcceptObstacle.gone);
    await _suggestions.chooseAccount(id, item.accountId!);
    if (categoryId != null) await _suggestions.chooseCategory(id, categoryId);
    return _launch(item);
  });

  Future<void> undoAccept(String id, Set<String> transactionIds) =>
      _transactions.atomically(() async {
        final isUndone = await _suggestions.changeStatus(
          id,
          from: SuggestionStatus.accepted,
          to: SuggestionStatus.pending,
        );
        if (isUndone) await _manualEntry.undo(transactionIds);
      });

  Future<bool> discard(String id) => _suggestions.changeStatus(
    id,
    from: SuggestionStatus.pending,
    to: SuggestionStatus.discarded,
  );

  Future<void> undoDiscard(String id) => _suggestions.changeStatus(
    id,
    from: SuggestionStatus.discarded,
    to: SuggestionStatus.pending,
  );

  Future<void> chooseCategory(String id, String categoryId) =>
      _suggestions.chooseCategory(id, categoryId);

  AcceptObstacle? _obstacleOf(ReviewItem item, {required bool isConfirmed}) {
    if (item.accountId == null) return AcceptObstacle.accountMissing;
    if (item.isHeld) return AcceptObstacle.held;
    if (item.isCovered) return AcceptObstacle.covered;
    if (item.categoryId == null) return AcceptObstacle.categoryMissing;
    if (item.needsConfirmation && !isConfirmed) {
      return AcceptObstacle.unconfirmed;
    }
    return null;
  }

  Future<SuggestionAccepted> _launch(ReviewItem item) async {
    final result = await _manualEntry.save(
      ManualEntryDraft(
        amountCents: item.amountCents,
        categoryId: item.categoryId,
        accountId: item.accountId!,
        date: item.date,
        description: item.isTransfer ? null : item.name,
        note: item.isTransfer ? item.name : null,
        installments: item.installments,
        rememberAccount: false,
      ),
    );
    return switch (result) {
      ManualEntrySaved(:final ids, :final inCompleteMonth) =>
        SuggestionAccepted(ids, inCompleteMonth: inCompleteMonth),
      ManualEntryRejected(:final errors) => throw StateError(
        'Sugestão recusada: $errors',
      ),
    };
  }
}

final suggestionReviewServiceProvider = Provider(
  (ref) => SuggestionReviewService(
    queue: ref.watch(reviewQueueServiceProvider),
    suggestions: ref.watch(suggestionsRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    manualEntry: ref.watch(manualEntryServiceProvider),
  ),
);
