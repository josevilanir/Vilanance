import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/lancar_controller.dart';
import 'amount_display.dart';
import 'lancar_actions.dart';
import 'lancar_header.dart';
import 'lancar_layout.dart';
import 'lancar_middle.dart';
import 'saved_line.dart';

/// T06 "+ Lançar". [categoryId] vem preenchido quando aberto pelo "+" de uma
/// linha do bloco Acompanhados; [batchId], no "Esqueceu algo?" do recebimento
/// (R4.10).
Future<void> showLancarSheet(
  BuildContext context, {
  String? categoryId,
  String? batchId,
}) async {
  final openSheets = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(openLancarSheetsProvider).._count += 1;
  try {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (context) =>
          LancarSheet(args: (categoryId: categoryId, batchId: batchId)),
    );
  } finally {
    openSheets._count -= 1;
  }
}

class OpenLancarSheets {
  int _count = 0;

  bool get isAnyOpen => _count > 0;
}

final openLancarSheetsProvider = Provider((ref) => OpenLancarSheets());

class LancarSheet extends ConsumerWidget {
  const LancarSheet({required this.args, super.key});

  final LancarArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final options = ref.watch(lancarOptionsProvider);
    return SizedBox.expand(
      child: switch (options) {
        AsyncData(:final value) => _LancarBody(args, value),
        AsyncError() => const _LancarFailure(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _LancarFailure extends StatelessWidget {
  const _LancarFailure();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      Align(alignment: Alignment.centerRight, child: CloseButton()),
      Expanded(
        child: Center(child: Text('Não foi possível abrir o lançamento.')),
      ),
    ],
  );
}

class _LancarBody extends ConsumerStatefulWidget {
  const _LancarBody(this.args, this.options);

  final LancarArgs args;
  final LancarOptions options;

  @override
  ConsumerState<_LancarBody> createState() => _LancarBodyState();
}

class _LancarBodyState extends ConsumerState<_LancarBody> {
  SavedEntry? _saved;

  @override
  Widget build(BuildContext context) {
    final provider = lancarControllerProvider(widget.args);
    final form = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final category = widget.options.all
        .where((c) => c.id == form.categoryId)
        .firstOrNull;

    return LancarLayout(
      header: LancarHeader(
        income: form.income,
        onChanged: controller.setIncome,
      ),
      value: Stack(
        alignment: Alignment.center,
        children: [
          Visibility(
            visible: _saved == null,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: AmountDisplay(
              cents: form.amountCents,
              errorText:
                  form.errors.contains(ManualEntryError.amountNotPositive)
                  ? 'Informe o valor'
                  : null,
            ),
          ),
          if (_saved case final entry?)
            SavedLine(
              entry,
              key: ValueKey(entry.ids.first),
              onUndone: () {
                if (mounted && _saved == entry) setState(() => _saved = null);
              },
            ),
        ],
      ),
      middle: LancarMiddle(args: widget.args, options: widget.options),
      footer: LancarActions(
        widget.args,
        widget.options,
        categoryName: category?.name,
        onAmountChanged: (cents) {
          setState(() => _saved = null);
          controller.setAmount(cents);
        },
        onSaveStarted: () => setState(() => _saved = null),
        onSavedAnother: (entry) => setState(() => _saved = entry),
      ),
    );
  }
}
