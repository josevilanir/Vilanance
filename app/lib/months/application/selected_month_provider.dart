import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/database_provider.dart';

class SelectedMonth extends Notifier<YearMonth> {
  YearMonth get _current => YearMonth.of(ref.read(clockProvider)());

  @override
  YearMonth build() => _current;

  bool get canGoNext => state.isBefore(_current);

  void previous() => state = state.previous;

  void next() {
    if (canGoNext) state = state.next;
  }

  void show(YearMonth month) =>
      state = month.isAfter(_current) ? _current : month;
}

final selectedMonthProvider = NotifierProvider<SelectedMonth, YearMonth>(
  SelectedMonth.new,
);
