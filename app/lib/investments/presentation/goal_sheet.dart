import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/amount_display.dart';
import '../../transactions/presentation/lancar/amount_keypad.dart';
import '../application/investment_goal_service.dart';
import 'unbroken_brl.dart';

const _saveFailed = 'Não consegui salvar a meta.';

Future<void> showGoalSheet(
  BuildContext context, {
  required int? currentCents,
  required bool discreet,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _GoalSheet(currentCents: currentCents, discreet: discreet),
);

class _GoalSheet extends ConsumerStatefulWidget {
  const _GoalSheet({required this.currentCents, required this.discreet});

  final int? currentCents;
  final bool discreet;

  @override
  ConsumerState<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends ConsumerState<_GoalSheet> {
  int _cents = 0;
  bool _isBusy = false;
  String? _error;

  Future<void> _save(int? cents) async {
    if (_isBusy) return;
    _isBusy = true;
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(investmentGoalServiceProvider).setGoal(cents);
      if (route?.isCurrent ?? false) navigator.pop();
    } on Object catch (error, stack) {
      debugPrint('Falha ao salvar a meta: ${error.runtimeType}\n$stack');
      if (mounted) {
        setState(() => _error = _saveFailed);
      } else if (messenger.mounted) {
        messenger.showSnackBar(const SnackBar(content: Text(_saveFailed)));
      }
    } finally {
      _isBusy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = widget.currentCents;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Quanto guardar por mês', style: text.titleLarge),
                if (current != null)
                  Text(
                    'Meta atual: '
                    '${unbrokenBrl(current, discreet: widget.discreet)}',
                    style: text.bodySmall!.copyWith(
                      color: context.colors.textVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          AmountDisplay(cents: _cents, errorText: _error),
          if (current != null)
            Center(
              child: TextButton(
                onPressed: () => _save(null),
                child: const Text('Apagar meta'),
              ),
            ),
          const SizedBox(height: 8),
          AmountKeypad(
            cents: _cents,
            showsSaveAndNew: false,
            onChanged: (cents) => setState(() {
              _cents = cents;
              _error = null;
            }),
            onSave: _cents > 0 ? () => _save(_cents) : null,
            onSaveAndNew: null,
          ),
        ],
      ),
    );
  }
}
