import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

class LimitTrackPainter extends CustomPainter {
  const LimitTrackPainter({
    required this.limitFraction,
    required this.spentFraction,
    required this.colors,
  });

  static const _height = 10.0;
  static const _dash = 4.0;
  static const _dashGap = 3.0;
  static const _dashWidth = 2.0;
  static const _dashOverhang = 10.0;

  final double limitFraction;
  final double spentFraction;
  final VColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    void bar(double width, Color color) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, middle - _height / 2, width, _height),
        const Radius.circular(_height / 2),
      ),
      Paint()..color = color,
    );
    bar(size.width, colors.track);
    bar(size.width * limitFraction, colors.primary.withValues(alpha: 0.5));

    final x = size.width * spentFraction;
    final line = Paint()
      ..color = colors.text
      ..strokeWidth = _dashWidth;
    final bottom = middle + _height / 2 + _dashOverhang;
    for (
      var y = middle - _height / 2 - _dashOverhang;
      y < bottom;
      y += _dash + _dashGap
    ) {
      canvas.drawLine(Offset(x, y), Offset(x, min(y + _dash, bottom)), line);
    }
  }

  @override
  bool shouldRepaint(LimitTrackPainter old) =>
      old.limitFraction != limitFraction ||
      old.spentFraction != spentFraction ||
      old.colors != colors;
}

class LimitHandle extends StatefulWidget {
  const LimitHandle({
    required this.name,
    required this.value,
    required this.increasedValue,
    required this.decreasedValue,
    required this.onNudge,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    super.key,
  });

  final String name;
  final String value;
  final String? increasedValue;
  final String? decreasedValue;
  final void Function({required bool up}) onNudge;
  final GestureDragStartCallback onStart;
  final GestureDragUpdateCallback onUpdate;
  final void Function({required bool cancelled}) onEnd;

  @override
  State<LimitHandle> createState() => _LimitHandleState();
}

class _LimitHandleState extends State<LimitHandle> {
  bool _cancelled = false;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    slider: true,
    label: 'Alça do limite de ${widget.name}',
    value: widget.value,
    increasedValue: widget.increasedValue,
    decreasedValue: widget.decreasedValue,
    onIncrease: widget.increasedValue == null
        ? null
        : () => widget.onNudge(up: true),
    onDecrease: widget.decreasedValue == null
        ? null
        : () => widget.onNudge(up: false),
    child: Listener(
      onPointerCancel: (_) => _cancelled = true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragDown: (_) => _cancelled = false,
        onHorizontalDragStart: widget.onStart,
        onHorizontalDragUpdate: widget.onUpdate,
        onHorizontalDragEnd: (_) => widget.onEnd(cancelled: _cancelled),
        onHorizontalDragCancel: () => widget.onEnd(cancelled: true),
        child: const Center(child: LimitKnob()),
      ),
    ),
  );
}

class LimitKnob extends StatelessWidget {
  const LimitKnob({super.key});

  static const _size = 24.0;

  @override
  Widget build(BuildContext context) => Container(
    width: _size,
    height: _size,
    decoration: BoxDecoration(
      color: context.colors.primary,
      shape: BoxShape.circle,
      border: Border.all(color: context.colors.surface1, width: 3),
    ),
  );
}

class LimitBubble extends StatelessWidget {
  const LimitBubble({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.text,
      borderRadius: BorderRadius.circular(VRadius.control),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium!.copyWith(color: context.colors.surface1),
      ),
    ),
  );
}
