import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../settings/application/settings_providers.dart';
import '../../transactions/presentation/undo_snack_bar.dart';
import '../application/review_queue.dart';
import '../application/suggestion_review_service.dart';
import 'suggestion_choices.dart';
import 'suggestion_tile.dart';

const _saveFailed = 'Não consegui salvar. A sugestão continua na lista.';
const _heldText =
    'Termine ou descarte o recebimento aberto desta conta para aceitar.';
const _coveredText =
    'Esta data já está no extrato recebido dessa conta. Não lancei de novo.';
const _noAccountText =
    'Nenhuma conta de banco cadastrada. Crie em Ajustes, Contas.';
const _hint =
    'Deslize para a direita para aceitar e para a esquerda para descartar. '
    'Toque para trocar a categoria.';

class ReviewQueueScreen extends ConsumerStatefulWidget {
  const ReviewQueueScreen({super.key});

  @override
  ConsumerState<ReviewQueueScreen> createState() => _ReviewQueueScreenState();
}

class _ReviewQueueScreenState extends ConsumerState<ReviewQueueScreen> {
  final _dismissed = <String>{};
  final _busy = <String>{};

  SuggestionReviewService get _service =>
      ref.read(suggestionReviewServiceProvider);

  List<CategoryRow> get _categories =>
      ref.read(categoriesProvider).value ?? const [];

  Future<bool> _guarded(String id, Future<bool> Function() action) async {
    if (!_busy.add(id)) return false;
    final messenger = ScaffoldMessenger.of(context);
    try {
      return await action();
    } catch (error, stack) {
      debugPrint('Falha ao revisar: ${error.runtimeType}\n$stack');
      if (messenger.mounted) _say(messenger, _saveFailed);
      return false;
    } finally {
      _busy.remove(id);
    }
  }

  void _say(ScaffoldMessengerState messenger, String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));

  void _offerUndo(
    ScaffoldMessengerState messenger,
    String id,
    String message,
    Future<void> Function() undo,
  ) {
    if (!messenger.mounted) return;
    showUndoSnackBar(
      messenger,
      message: message,
      actionLabel: 'Desfazer',
      action: () async {
        await undo();
        if (mounted) setState(() => _dismissed.remove(id));
      },
    );
  }

  Future<bool> _discard(ReviewItem item) => _guarded(item.id, () async {
    final service = _service;
    final messenger = ScaffoldMessenger.of(context);
    if (!await service.discard(item.id)) return false;
    _offerUndo(
      messenger,
      item.id,
      'Sugestão descartada',
      () => service.undoDiscard(item.id),
    );
    return true;
  });

  Future<bool> _accept(ReviewItem item) => _guarded(item.id, () async {
    final service = _service;
    final messenger = ScaffoldMessenger.of(context);
    String? accountId;
    String? categoryId;
    var isConfirmed = false;
    while (true) {
      final result = await service.accept(
        item.id,
        accountId: accountId,
        categoryId: categoryId,
        isConfirmed: isConfirmed,
      );
      switch (result) {
        case SuggestionAccepted(:final transactionIds, :final inCompleteMonth):
          _offerUndo(
            messenger,
            item.id,
            inCompleteMonth ? 'Lançado num mês já completo' : 'Lançado',
            () => service.undoAccept(item.id, transactionIds),
          );
          return true;
        case SuggestionNotAccepted(:final obstacle, item: final current):
          if (!mounted) return false;
          switch (obstacle) {
            case AcceptObstacle.accountMissing:
              accountId = await _pickAccount();
              if (accountId == null) return false;
            case AcceptObstacle.categoryMissing:
              categoryId = await _pickCategory(null);
              if (categoryId == null) return false;
            case AcceptObstacle.unconfirmed:
              isConfirmed = await confirmSuggestion(context, current!);
              if (!isConfirmed) return false;
            case AcceptObstacle.held:
              _say(messenger, _heldText);
              return false;
            case AcceptObstacle.covered:
              _say(messenger, _coveredText);
              return false;
            case AcceptObstacle.gone:
              return false;
          }
      }
    }
  });

  Future<String?> _pickAccount() async {
    final accounts = [
      for (final a in ref.read(accountsProvider).value ?? const <AccountRow>[])
        if (a.kind.isImportable) a,
    ];
    if (accounts.isEmpty) {
      _say(ScaffoldMessenger.of(context), _noAccountText);
      return null;
    }
    return pickSuggestionAccount(context, accounts: accounts);
  }

  Future<String?> _pickCategory(String? current) => pickSuggestionCategory(
    context,
    categories: _categories,
    current: current,
  );

  Future<void> _changeCategory(ReviewItem item) => _guarded(item.id, () async {
    final service = _service;
    final picked = await _pickCategory(item.categoryId);
    if (picked != null) await service.chooseCategory(item.id, picked);
    return false;
  });

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(reviewQueueProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final isDiscreet = ref.watch(discreetModeProvider);
    final items = [
      for (final item in queue.value ?? const <ReviewItem>[])
        if (!_dismissed.contains(item.id)) item,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Para revisar')),
      body: switch (queue) {
        _ when queue.hasError => const _Notice(
          'Não consegui ler as sugestões.',
        ),
        _ when !queue.hasValue => const Center(
          child: CircularProgressIndicator(),
        ),
        _ when items.isEmpty => const _Notice(
          'Tudo revisado. Quando o banco avisar uma compra, ela aparece aqui.',
        ),
        _ => ListView.builder(
          padding: EdgeInsets.only(
            bottom: 32 + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: items.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Text(
                  _hint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              );
            }
            final item = items[index - 1];
            return SuggestionTile(
              key: ValueKey(item.id),
              item: item,
              category: categories
                  .where((c) => c.id == item.categoryId)
                  .firstOrNull,
              account: accounts
                  .where((a) => a.id == item.accountId)
                  .firstOrNull,
              isDiscreet: isDiscreet,
              onAccept: () => _accept(item),
              onDiscard: () => _discard(item),
              onDismissed: () {
                if (mounted) setState(() => _dismissed.add(item.id));
              },
              onTap: () => _changeCategory(item),
            );
          },
        ),
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
