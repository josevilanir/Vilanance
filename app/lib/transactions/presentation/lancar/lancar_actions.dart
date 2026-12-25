import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/tokens.dart';
import '../../application/lancar_controller.dart';
import '../../application/manual_entry_service.dart';
import '../undo_snack_bar.dart';
import 'amount_keypad.dart';
import 'owner_field.dart';
import 'saved_line.dart';

const _saveFailedMessage = 'Não consegui salvar.';

class LancarActions extends ConsumerStatefulWidget {
  const LancarActions(
    this.args,
    this.options, {
    required this.onAmountChanged,
    required this.onSaveStarted,
    required this.onSavedAnother,
    super.key,
    this.categoryName,
  });

  final LancarArgs args;
  final LancarOptions options;
  final String? categoryName;
  final ValueChanged<int> onAmountChanged;
  final VoidCallback onSaveStarted;
  final ValueChanged<SavedEntry> onSavedAnother;

  @override
  ConsumerState<LancarActions> createState() => _LancarActionsState();
}

class _LancarActionsState extends ConsumerState<LancarActions> {
  bool _isSaving = false;
  bool _hasFailed = false;

  Future<void> _save({required bool another}) async {
    if (_isSaving) return;
    _isSaving = true;
    final provider = lancarControllerProvider(widget.args);
    final controller = ref.read(provider.notifier);
    final service = ref.read(manualEntryServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    final cents = ref.read(provider).amountCents;
    final message =
        '${widget.categoryName ?? 'Lançamento'}: ${formatBrl(cents)} salvo';
    var isClosing = false;
    setState(() => _hasFailed = false);
    widget.onSaveStarted();
    try {
      final ManualEntryResult result;
      try {
        result = await controller.submit(widget.options.defaultAccountId);
      } catch (error, stack) {
        debugPrint('Falha ao salvar: ${error.runtimeType}\n$stack');
        if (mounted) {
          setState(() => _hasFailed = true);
        } else if (messenger.mounted) {
          messenger.showSnackBar(
            const SnackBar(content: Text(_saveFailedMessage)),
          );
        }
        return;
      }
      if (result is! ManualEntrySaved) return;
      final ids = result.ids;
      if (another && mounted) {
        controller.resetForNext();
        widget.onSavedAnother((message: message, ids: ids));
        return;
      }
      if (route?.isCurrent ?? false) {
        isClosing = true;
        navigator.pop();
      }
      showUndoSnackBar(
        messenger,
        message: message,
        actionLabel: 'Desfazer',
        action: () => service.undo(ids),
      );
    } finally {
      _isSaving = isClosing;
    }
  }

  String? _problem() {
    if (_hasFailed) return _saveFailedMessage;
    final isOwnerRefused = ref.watch(
      lancarControllerProvider(widget.args).select((f) => f.showsOwnerProblem),
    );
    return isOwnerRefused ? ownerTooSmallMessage : null;
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_problem() case final problem?)
        Semantics(
          liveRegion: true,
          child: Text(
            problem,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium!.copyWith(color: context.colors.danger),
          ),
        ),
      AmountKeypad(
        cents: ref.watch(
          lancarControllerProvider(widget.args).select((f) => f.amountCents),
        ),
        onChanged: (cents) {
          setState(() => _hasFailed = false);
          widget.onAmountChanged(cents);
        },
        onSave: () => _save(another: false),
        onSaveAndNew: () => _save(another: true),
      ),
    ],
  );
}
