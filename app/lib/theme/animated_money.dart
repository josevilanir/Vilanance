import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

class AnimatedMoney extends StatelessWidget {
  const AnimatedMoney(
    this.cents, {
    required this.discreet,
    this.signed = false,
    this.style,
    super.key,
  });

  static const _duration = Duration(milliseconds: 300);

  final int cents;
  final bool discreet;
  final bool signed;
  final TextStyle? style;

  String _format(int value) =>
      formatBrl(value, signed: signed, discreet: discreet);

  Widget _text(int value) =>
      Text(_format(value), semanticsLabel: _format(cents), style: style);

  @override
  Widget build(BuildContext context) {
    if (discreet || MediaQuery.disableAnimationsOf(context)) {
      return _text(cents);
    }
    return TweenAnimationBuilder<int>(
      tween: IntTween(end: cents),
      duration: _duration,
      curve: Curves.easeOut,
      builder: (context, value, _) => _text(value),
    );
  }
}
