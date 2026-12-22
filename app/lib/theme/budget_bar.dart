import 'dart:async';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

class BudgetBar extends StatefulWidget {
  const BudgetBar({
    required this.fraction,
    super.key,
    this.extraFraction = 0,
    this.band,
    this.color,
    this.vibrateOnExceed = false,
  });

  final double fraction;
  final double extraFraction;
  final BudgetBand? band;
  final Color? color;
  final bool vibrateOnExceed;

  @override
  State<BudgetBar> createState() => _BudgetBarState();
}

class _BudgetBarState extends State<BudgetBar>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 300);
  static const _height = 10.0;
  static const _radius = Radius.circular(5);

  late final AnimationController _controller;
  late double _fromFraction;
  late double _toFraction;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.fraction.clamp(0.0, 1.0);
    _fromFraction = initial;
    _toFraction = initial;
    _controller = AnimationController(vsync: this, duration: _duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_disableAnimations && _controller.isAnimating) {
      _controller.stop();
      _fromFraction = _toFraction;
    }
  }

  @override
  void didUpdateWidget(BudgetBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.vibrateOnExceed &&
        oldWidget.band != null &&
        oldWidget.band != BudgetBand.exceeded &&
        widget.band == BudgetBand.exceeded) {
      unawaited(HapticFeedback.lightImpact());
    }
    final next = widget.fraction.clamp(0.0, 1.0);
    if (next != _toFraction) {
      if (_disableAnimations) {
        _controller.stop();
        _fromFraction = next;
        _toFraction = next;
      } else {
        _fromFraction = _currentFraction;
        _toFraction = next;
        unawaited(_controller.forward(from: 0));
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _currentFraction {
    if (!_controller.isAnimating) return _toFraction;
    final t = Curves.easeInOut.transform(_controller.value);
    return _fromFraction + (_toFraction - _fromFraction) * t;
  }

  Color _fillColor(VColors c) {
    if (widget.color case final color?) return color;
    return switch (widget.band) {
      BudgetBand.within || BudgetBand.awaitingBase => c.primary,
      BudgetBand.attention => c.warningFill,
      BudgetBand.exceeded => c.dangerFill,
      null => c.text,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fill = _fillColor(c);
    return SizedBox(
      height: _height,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(_radius),
        child: LayoutBuilder(
          builder: (context, box) => ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              final base = _currentFraction;
              final rawTotal = widget.fraction < 0
                  ? widget.fraction + widget.extraFraction
                  : base + widget.extraFraction;
              final extra = rawTotal.clamp(0.0, 1.0) - base;
              return Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: c.track)),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: box.maxWidth * base,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: extra > 0
                            ? null
                            : const BorderRadius.horizontal(right: _radius),
                      ),
                    ),
                  ),
                  if (extra > 0)
                    Positioned(
                      left: box.maxWidth * base,
                      top: 0,
                      bottom: 0,
                      width: box.maxWidth * extra,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: fill.withValues(alpha: 0.5),
                          borderRadius: const BorderRadius.horizontal(
                            right: _radius,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
