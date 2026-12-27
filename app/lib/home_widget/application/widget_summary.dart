import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';

import '../../l10n/dates.dart';

const _noTrackedText = 'Escolha o que acompanhar';
const _fullPercent = 100;

@immutable
class WidgetSummary {
  const WidgetSummary({
    required this.month,
    required this.title,
    required this.value,
    this.percent,
    this.band,
  });

  factory WidgetSummary.from(
    TrackedOverview overview, {
    required YearMonth month,
    required bool discreet,
  }) {
    final title = monthHeading(month, currentYear: month.year);
    if (discreet) {
      return WidgetSummary(
        month: month,
        title: title,
        value: formatBrl(0, discreet: true),
      );
    }
    final spent = overview.spentCents;
    final limit = overview.limitCents;
    final hasBar = overview.lines.isNotEmpty && limit > 0;
    return WidgetSummary(
      month: month,
      title: title,
      value: overview.lines.isEmpty
          ? _noTrackedText
          : hasBar
          ? '${formatBrl(spent)} de ${formatBrl(limit)}'
          : formatBrl(spent),
      percent: hasBar
          ? (spent * _fullPercent ~/ limit).clamp(0, _fullPercent)
          : null,
      band: hasBar ? bandFor(spent, limit) : null,
    );
  }

  final YearMonth month;
  final String title;
  final String value;
  final int? percent;
  final BudgetBand? band;

  @override
  bool operator ==(Object other) =>
      other is WidgetSummary &&
      other.month == month &&
      other.title == title &&
      other.value == value &&
      other.percent == percent &&
      other.band == band;

  @override
  int get hashCode => Object.hash(month, title, value, percent, band);
}
