import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../months/application/month_status_service.dart';
import '../../theme/tokens.dart';
import 'missing_coverage_sheet.dart';

class MissingCoverageButton extends ConsumerStatefulWidget {
  const MissingCoverageButton({required this.month, super.key});

  final YearMonth month;

  @override
  ConsumerState<MissingCoverageButton> createState() =>
      _MissingCoverageButtonState();
}

class _MissingCoverageButtonState extends ConsumerState<MissingCoverageButton> {
  var _isSheetOpen = false;

  Future<void> _openSheet() async {
    if (_isSheetOpen) return;
    _isSheetOpen = true;
    await showMissingCoverageSheet(context, widget.month);
    _isSheetOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final completeness = ref
        .watch(monthCompletenessProvider(widget.month))
        .value;
    final count = completeness?.missing.length ?? 0;
    if (completeness == null || count == 0) return const SizedBox.shrink();
    final c = context.colors;
    final label = count == 1
        ? 'Falta receber 1 extrato'
        : 'Falta receber $count extratos';
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: IconButton(
        onPressed: _openSheet,
        icon: Icon(
          Icons.error_outline_rounded,
          color: completeness.status == MonthStatus.partial
              ? c.warning
              : c.textVariant,
          semanticLabel: label,
        ),
      ),
    );
  }
}
