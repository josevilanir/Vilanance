import 'dart:math';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../application/home_providers.dart';
import 'pace_painter.dart';

const _height = 104.0;
const _labelLine = 14.0;

class PaceChart extends StatefulWidget {
  const PaceChart({
    required this.month,
    required this.pace,
    required this.showPrevious,
    required this.discreet,
    super.key,
  });

  final YearMonth month;
  final Pace pace;
  final bool showPrevious;
  final bool discreet;

  @override
  State<PaceChart> createState() => _PaceChartState();
}

class _PaceChartState extends State<PaceChart> {
  int? _dragDay;

  void _select(int? day) => setState(() => _dragDay = day);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final labelHeight = MediaQuery.textScalerOf(context).scale(_labelLine);
      final geometry = PaceGeometry(
        width: constraints.maxWidth,
        top: labelHeight + paceLabelGap + 2,
        days: widget.month.lastDay.day,
        pace: widget.pace,
        showPrevious: widget.showPrevious,
      );
      final count = widget.pace.curve.length;
      final dragDay = count == 0 ? null : _dragDay?.clamp(1, count);
      final day = dragDay ?? (count == 0 ? null : widget.pace.todayDay);
      final anchor = day == null ? null : geometry.curve[day - 1];
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (d) =>
            _select(geometry.dayAt(d.localPosition.dx)),
        onHorizontalDragUpdate: (d) =>
            _select(geometry.dayAt(d.localPosition.dx)),
        onHorizontalDragEnd: (_) => _select(null),
        onHorizontalDragCancel: () => _select(null),
        child: SizedBox(
          height: _height,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: PacePainter(geometry, anchor, context.colors),
                ),
              ),
              if (anchor != null)
                Positioned.fill(
                  child: CustomSingleChildLayout(
                    delegate: _AboveAnchor(anchor),
                    child: _label(context, day!, dragging: dragDay != null),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _label(BuildContext context, int day, {required bool dragging}) {
    final value = formatBrl(
      widget.pace.curve[day - 1],
      discreet: widget.discreet,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        dragging ? 'dia $day · $value' : 'hoje, dia $day',
        maxLines: 1,
        style: Theme.of(context).textTheme.labelSmall!.copyWith(
          color: context.colors.textVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AboveAnchor extends SingleChildLayoutDelegate {
  const _AboveAnchor(this.anchor);

  final Offset anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (anchor.dx - childSize.width / 2).clamp(
      0,
      max(0, size.width - childSize.width),
    ),
    max(0, anchor.dy - paceLabelGap - childSize.height),
  );

  @override
  bool shouldRelayout(_AboveAnchor old) => old.anchor != anchor;
}
