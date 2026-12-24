import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/database_provider.dart';
import '../../l10n/dates.dart';
import '../application/selected_month_provider.dart';

class MonthSelector extends ConsumerStatefulWidget {
  const MonthSelector({this.style, super.key});

  final TextStyle? style;

  @override
  ConsumerState<MonthSelector> createState() => _MonthSelectorState();
}

class _MonthSelectorState extends ConsumerState<MonthSelector> {
  static const _minDrag = 48.0;

  double _dragged = 0;

  void _onDragEnd(DragEndDetails details) {
    if (_dragged.abs() < _minDrag) return;
    final selector = ref.read(selectedMonthProvider.notifier);
    _dragged > 0 ? selector.previous() : selector.next();
  }

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final selector = ref.read(selectedMonthProvider.notifier);
    final currentYear = ref.read(clockProvider)().year;
    final canGoNext = selector.canGoNext;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: (_) => _dragged = 0,
      onHorizontalDragUpdate: (details) => _dragged += details.primaryDelta!,
      onHorizontalDragEnd: _onDragEnd,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Mês anterior',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: selector.previous,
          ),
          Flexible(
            child: Semantics(
              container: true,
              label: 'Mês',
              value: monthTitle(month),
              decreasedValue: monthTitle(month.previous),
              increasedValue: canGoNext ? monthTitle(month.next) : null,
              onDecrease: selector.previous,
              onIncrease: canGoNext ? selector.next : null,
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  monthHeading(month, currentYear: currentYear),
                  style: widget.style,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Próximo mês',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: canGoNext ? selector.next : null,
          ),
        ],
      ),
    );
  }
}
