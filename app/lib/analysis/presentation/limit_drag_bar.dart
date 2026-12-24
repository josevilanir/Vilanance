import 'dart:async';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tokens.dart';
import '../application/limit_draft.dart';
import 'limit_drag_parts.dart';

typedef _Drag = ({double fromX, int start, int scale, int cents});

class LimitDragBar extends StatefulWidget {
  const LimitDragBar({
    required this.categoryId,
    required this.name,
    required this.limitCents,
    required this.spentCents,
    required this.upCents,
    required this.downCents,
    required this.discreet,
    required this.ceilingCents,
    required this.currentLimit,
    required this.onRelease,
    required this.onNudge,
    super.key,
  });

  final String categoryId;
  final String name;
  final int limitCents;
  final int spentCents;
  final int? upCents;
  final int? downCents;
  final bool discreet;
  final int? ceilingCents;
  final int Function() currentLimit;
  final ValueChanged<int> onRelease;
  final void Function({required bool up}) onNudge;

  @override
  State<LimitDragBar> createState() => _LimitDragBarState();
}

class _LimitDragBarState extends State<LimitDragBar> {
  static const _target = 48.0;

  _Drag? _drag;

  String _money(int cents) => formatBrl(cents, discreet: widget.discreet);

  String? _optionalMoney(int? cents) => cents == null ? null : _money(cents);

  int _scaleFor(int limit) =>
      limitScaleCents(spentCents: widget.spentCents, limitCents: limit);

  void _start(DragStartDetails details) {
    final start = widget.currentLimit();
    setState(() {
      _drag = (
        fromX: details.globalPosition.dx,
        start: start,
        scale: _scaleFor(start),
        cents: start,
      );
    });
  }

  void _update(DragUpdateDetails details, double track) {
    final drag = _drag;
    if (drag == null) return;
    final moved = (details.globalPosition.dx - drag.fromX) / track;
    final raw = (drag.start + moved * drag.scale).round();
    final cents = draggedLimit(
      start: drag.start,
      raw: raw.clamp(0, drag.scale),
      ceiling: widget.ceilingCents,
    );
    if (cents == drag.cents) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _drag = (
        fromX: drag.fromX,
        start: drag.start,
        scale: drag.scale,
        cents: cents,
      );
    });
  }

  void _finish({required bool cancelled}) {
    final drag = _drag;
    if (drag == null) return;
    setState(() => _drag = null);
    if (!cancelled && drag.cents != drag.start) widget.onRelease(drag.cents);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final track = box.maxWidth - _target;
      final drag = _drag;
      final cents = drag?.cents ?? widget.limitCents;
      final scale = drag?.scale ?? _scaleFor(widget.limitCents);
      final fraction = (cents / scale).clamp(0.0, 1.0);
      return SizedBox(
        height: _target,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              left: _target / 2,
              right: _target / 2,
              child: CustomPaint(
                painter: LimitTrackPainter(
                  limitFraction: fraction,
                  spentFraction: (widget.spentCents / scale).clamp(0.0, 1.0),
                  colors: context.colors,
                ),
              ),
            ),
            Positioned(
              left: fraction * track,
              width: _target,
              height: _target,
              child: LimitHandle(
                key: ValueKey(('limit-handle', widget.categoryId)),
                name: widget.name,
                value: _money(widget.limitCents),
                increasedValue: _optionalMoney(widget.upCents),
                decreasedValue: _optionalMoney(widget.downCents),
                onNudge: widget.onNudge,
                onStart: _start,
                onUpdate: (details) => _update(details, track),
                onEnd: _finish,
              ),
            ),
            if (drag != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: _target,
                child: Align(
                  alignment: Alignment(fraction * 2 - 1, 0),
                  child: LimitBubble(
                    key: ValueKey(('limit-bubble', widget.categoryId)),
                    text: _money(cents),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
