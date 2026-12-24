import 'dart:math';

const _fineStepCents = 1000;
const _coarseStepCents = 5000;
const _fineLimitCents = 100000;
const _minScaleCents = 20000;

int _stepFor(int cents) =>
    cents <= _fineLimitCents ? _fineStepCents : _coarseStepCents;

int snapLimit(int cents) {
  final step = _stepFor(cents);
  return max((cents + step ~/ 2) ~/ step * step, _fineStepCents);
}

int nudgeLimit(int cents, {required bool up}) {
  if (up) {
    final step = _stepFor(cents + 1);
    return (cents ~/ step + 1) * step;
  }
  final step = _stepFor(cents);
  return max((cents - 1) ~/ step * step, _fineStepCents);
}

int limitScaleCents({required int spentCents, required int limitCents}) {
  final spentWithSlack = (spentCents * 3 + 1) ~/ 2;
  final end = max(max(limitCents * 2, spentWithSlack), _minScaleCents);
  final step = _stepFor(end);
  return (end + step - 1) ~/ step * step;
}
