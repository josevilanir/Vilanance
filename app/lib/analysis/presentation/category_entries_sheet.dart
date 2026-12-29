import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../settings/application/settings_providers.dart';
import '../../shell/routes.dart';
import '../application/analysis_providers.dart';
import 'analysis_views.dart';

Future<void> showCategoryEntriesSheet(
  BuildContext context, {
  required LedgerSide side,
  required AnalysisChart chart,
  required AnalysisSelection selection,
  required ValueChanged<Set<String?>> onOpenStatement,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => FractionallySizedBox(
    key: const Key('category-entries'),
    heightFactor: _heightFactor,
    child: _CategoryEntriesSheet(
      side: side,
      chart: chart,
      selection: selection,
      onOpenStatement: onOpenStatement,
    ),
  ),
);

const _heightFactor = 0.75;

class _CategoryEntriesSheet extends ConsumerWidget {
  const _CategoryEntriesSheet({
    required this.side,
    required this.chart,
    required this.selection,
    required this.onOpenStatement,
  });

  final LedgerSide side;
  final AnalysisChart chart;
  final AnalysisSelection selection;
  final ValueChanged<Set<String?>> onOpenStatement;

  void _closeAfterFrame(BuildContext context) {
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route?.isCurrent ?? false) navigator.pop();
    });
  }

  void _openStatement(BuildContext context, Set<String?> categoryIds) {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    Navigator.of(context).pop();
    onOpenStatement(categoryIds);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(analysisProvider);
    final discreet = ref.watch(discreetModeProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: switch (state) {
        AsyncValue(hasError: true) => const Center(
          child: Text('Não foi possível carregar a análise.'),
        ),
        AsyncValue(:final value?) => _entries(context, value, discreet),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _entries(BuildContext context, AnalysisData data, bool discreet) {
    final shown = selection.availableIn(data, side, chart);
    if (shown == null) {
      _closeAfterFrame(context);
      return const SizedBox.shrink();
    }
    return AnalysisEntries(
      data: data,
      side: side,
      selected: shown,
      discreet: discreet,
      onOpenEntry: (id) => context.push(Routes.transaction(id)),
      onOpenStatement: () => _openStatement(context, shown.categoryIds),
    );
  }
}
